local function config()
    local dapui = require "dapui"
    local listeners = require("dap").listeners.before

    dapui.setup {
        layouts = {
            { elements = { "scopes", "breakpoints", "stacks", "watches" }, position = "right", size = 50 },
            { elements = { "repl", "console" }, position = "bottom", size = 10 },
        },
    }

    local function open()
        dapui.open()
    end

    local function close()
        dapui.close()
    end

    listeners.attach.dapui_config = open
    listeners.launch.dapui_config = open
    listeners.event_terminated.dapui_config = close
    listeners.event_exited.dapui_config = close
end

return {
    "mfussenegger/nvim-dap",
    cmd = { "DapContinue", "DapToggleBreakpoint", "DapStepInto", "DapStepOver", "DapStepOut", "DapTerminate" },
    dependencies = {
        "rcarriga/nvim-dap-ui",
        { "theHamsta/nvim-dap-virtual-text", opts = {} },
    },
    config = config,
}
