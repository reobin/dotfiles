import { defineHexConfig } from "@hex/commands"

export default defineHexConfig({
  transformations: {
    "add-final-period": {
      name: "Add final period",
      description: "End a dictation with a period if it lacks final punctuation.",
      transform: (text) => {
        const end = text.trimEnd()
        if (!end || /[.!?…]["'”’»)}\]]*$/.test(end)) return text
        return end.replace(/[,;:]+$/, "") + "." + text.slice(end.length)
      },
    },
  },
})
