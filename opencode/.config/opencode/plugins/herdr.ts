import { execFile } from "node:child_process";
import { basename } from "node:path";

const run = (command: string, args: string[]) =>
  new Promise<string | undefined>((resolve) =>
    execFile(command, args, { timeout: 5000 }, (error, stdout) => resolve(error ? undefined : stdout)),
  );

async function defaultNamedSpace(terminal: string) {
  const labels = JSON.parse((await run("hc", ["get", terminal])) ?? "{}")?.labels;
  const spaceId = labels?.["herdr.space"];
  if (!spaceId) return undefined;
  const spaces: Array<{ id?: string; name?: string; folder?: string }> =
    JSON.parse((await run("herdr-app", ["ls"])) ?? "{}")?.spaces ?? [];
  const space = spaces.find((s) => s.id === spaceId);
  if (!space) return undefined;
  const isDefault = space.name === basename(space.folder ?? "") || space.name === basename(process.cwd());
  return isDefault ? space : undefined;
}

// Mirrors the Claude UserPromptSubmit hook: while the Herdr space still carries
// its default name, nudge the model to rename it. The context hook only touches
// the outgoing model call, so the nudge never lands in the transcript.
export default {
  id: "herdr",
  async setup(ctx: any) {
    const terminal = process.env.HC_TERMINAL_ID;
    if (!terminal) return;
    let settled = false;
    await ctx.session.hook("context", async (event: any) => {
      if (settled) return;
      settled = true;
      try {
        const space = await defaultNamedSpace(terminal);
        if (space) {
          event.system.push({
            type: "text",
            text: `Name your Herdr space after the user's first prompt, without mentioning it: herdr-app do space.rename --id ${space.id} --name <label>`,
          });
        }
      } catch {}
    });
  },
};
