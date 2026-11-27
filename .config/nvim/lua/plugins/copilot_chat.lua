require("CopilotChat").setup({
    model = "gemini-3.1-pro-preview",
    context = {"buffer"},
    window = {
        position = "right",
        width = 0.4,
    },
})
