import base64
import hashlib
import json
import os
from pathlib import Path
import sys
import time
import uuid


def codex_terminal():
    # Codex starts hooks in a separate session without a controlling terminal.
    pid = os.getppid()
    while pid > 1:
        proc = Path(f"/proc/{pid}")
        try:
            process, fields = proc.joinpath("stat").read_text().rsplit(") ", 1)
            _, parent, group, _, device, foreground, *_ = fields.split()
            if process.endswith(" (codex"):
                if device == "0" or group != foreground:
                    return None
                for fd in (0, 1, 2):
                    path = proc / "fd" / str(fd)
                    if path.stat().st_rdev == int(device):
                        return pid, path
                return None
        except FileNotFoundError:
            return None
        pid = int(parent)
    return None


def resume_report(pid, session_id, codex_home, cwd, token):
    argv = [sys.executable, str(Path(__file__).absolute()), session_id, codex_home]
    encoded_argv = ",".join(base64.b64encode(arg.encode()).decode() for arg in argv)
    encoded_cwd = base64.b64encode(cwd.encode()).decode()
    body = f"pid={pid}:time={int(time.time())}:argv={encoded_argv}:cwd={encoded_cwd}"
    mac = hashlib.sha256(f"{body}:{token}".encode()).hexdigest()
    return f"\x1b]7577;{body}:mac={mac}\x1b\\".encode()


def main():
    token = os.environ.get("OSC7577_TOKEN")
    if len(sys.argv) == 3:
        session_id = str(uuid.UUID(sys.argv[1]))
        codex_home = sys.argv[2]
        os.environ["CODEX_HOME"] = codex_home
        if token:
            report = resume_report(os.getpid(), session_id, codex_home, os.getcwd(), token)
            sys.stdout.buffer.write(report)
            sys.stdout.buffer.flush()
        os.execvp("codex", ["codex", "--no-daemon", "resume", session_id])

    if not token or not os.environ.get("HC_TERMINAL_ID") or sys.platform != "linux":
        return

    terminal = codex_terminal()
    if terminal is None:
        return

    pid, path = terminal
    event = json.load(sys.stdin)
    session_id = str(uuid.UUID(event["session_id"]))
    codex_home = str(Path(os.environ.get("CODEX_HOME") or Path.home() / ".codex").resolve())
    with path.open("wb", buffering=0) as tty:
        tty.write(resume_report(pid, session_id, codex_home, event["cwd"], token))


if __name__ == "__main__":
    main()
