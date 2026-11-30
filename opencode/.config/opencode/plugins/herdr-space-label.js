import { execFile } from "node:child_process"
import { homedir } from "node:os"
import { join } from "node:path"
import { promisify } from "node:util"

const exec = promisify(execFile)

export default {
  id: "herdr-space-label",
  async setup(ctx) {
    if (!process.env.HC_TERMINAL_ID) return

    const pending = new Set()
    const script = join(process.env.CODEX_HOME || join(homedir(), ".codex"), "herdr-space-label.sh")

    await ctx.session.hook("prompt", ({ sessionID }) => {
      pending.add(sessionID)
    })

    await ctx.session.hook("context", async (event) => {
      if (!pending.delete(event.sessionID)) return

      try {
        const { stdout } = await exec("bash", [script], { cwd: ctx.location.directory, timeout: 5000 })
        if (stdout.trim()) event.system.push({ type: "text", text: stdout.trim() })
      } catch (error) {
        console.warn("herdr-space-label:", error.message)
      }
    })
  },
}
