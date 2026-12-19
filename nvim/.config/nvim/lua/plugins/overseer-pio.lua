-- Overseer template para PlatformIO (ESP32/ESP8266/Arduino AVR)
-- Salve em: ~/.config/nvim/lua/plugins/overseer-pio.lua
-- Adicione ao lazyvim plugins: { import = "plugins.overseer-pio" }

return {
  "stevearc/overseer.nvim",
  config = function(_, opts)
    local overseer = require("overseer")
    overseer.setup(opts)

    local function pio_cmd(subcmd, env, extra)
      local cmd = { "pio" }
      for _, arg in ipairs(subcmd) do
        table.insert(cmd, arg)
      end
      if env and env ~= "" then
        table.insert(cmd, "-e")
        table.insert(cmd, env)
      end
      if extra then
        for _, arg in ipairs(extra) do
          table.insert(cmd, arg)
        end
      end
      return cmd
    end

    local pio_specs = {
      { name = "PIO Build", subcmd = { "run" } },
      { name = "PIO Upload", subcmd = { "run" }, extra = { "-t", "upload" } },
      {
        name = "PIO Monitor",
        subcmd = { "device", "monitor" },
        components = { "default", { "on_output_quickfix", open = false } },
      },
      { name = "PIO Clean", subcmd = { "run" }, extra = { "-t", "clean" } },
      {
        name = "PIO Build & Upload",
        subcmd = { "run" },
        extra = { "-t", "upload" },
        components = {
          { "on_complete_dispose", statuses = { "SUCCESS" } },
          "default",
        },
      },
      { name = "PIO CompileDB", subcmd = { "run" }, extra = { "-t", "compiledb" } },
    }

    local function find_pio_root()
      local buf = vim.api.nvim_buf_get_name(0)
      local start = (buf ~= "" and vim.fs.dirname(buf)) or vim.fn.getcwd()
      local found = vim.fs.find("platformio.ini", { upward = true, path = start })[1]
      if found then
        return vim.fs.dirname(found)
      end
      if vim.fn.filereadable(vim.fn.getcwd() .. "/platformio.ini") == 1 then
        return vim.fn.getcwd()
      end
      return nil
    end

    -- Adiciona templates ao overseer
    for _, spec in ipairs(pio_specs) do
      overseer.register_template({
        name = spec.name,
        builder = function(params)
          return {
            cmd = pio_cmd(spec.subcmd, params.env, spec.extra),
            cwd = find_pio_root(),
            components = vim.deepcopy(spec.components or { "default" }),
          }
        end,
        params = {
          env = {
            type = "string",
            default = "",
            optional = true,
            desc = "Environment do platformio.ini (vazio = default_envs)",
          },
        },
        condition = {
          callback = function()
            return find_pio_root() ~= nil
          end,
        },
      })
    end

    -- ============================================================
    -- Templates HDL: Verilog / SystemVerilog / VHDL / UVM
    -- Simuladores: Icarus Verilog, Verilator, GHDL, QuestaSim, VCS (UVM)
    -- ============================================================
    overseer.register_template({
      name = "HDL IVerilog Run",
      builder = function(params)
        local file = vim.fn.expand("%:p")
        local out = "/tmp/" .. vim.fn.expand("%:t:r") .. ".vvp"
        local cmd = { "iverilog", "-g2012", "-o", out, file }
        if params.top and params.top ~= "" then
          table.insert(cmd, 1, "-s")
          table.insert(cmd, 2, params.top)
        end
        return { cmd = cmd, components = { "default" } }
      end,
      params = {
        top = { type = "string", default = "", desc = "Top module name (opcional)" },
      },
      condition = { filetype = { "verilog", "systemverilog" } },
    })

    overseer.register_template({
      name = "HDL IVerilog Exec",
      builder = function()
        return {
          cmd = { "vvp", "/tmp/" .. vim.fn.expand("%:t:r") .. ".vvp" },
          components = { "default" },
        }
      end,
      condition = { filetype = { "verilog", "systemverilog" } },
    })

    overseer.register_template({
      name = "HDL Verilator Lint",
      builder = function()
        return {
          cmd = { "verilator", "--lint-only", "-Wall", vim.fn.expand("%:p") },
          components = { "default" },
        }
      end,
      condition = { filetype = { "verilog", "systemverilog" } },
    })

    overseer.register_template({
      name = "HDL GHDL Run",
      builder = function(params)
        local file = vim.fn.expand("%:p")
        local top = (params.top and params.top ~= "") and params.top or vim.fn.expand("%:t:r")
        return {
          cmd = { "bash", "-c", string.format(
            "ghdl -a %s && ghdl -e %s && ghdl -r %s --stop-time=%s",
            vim.fn.shellescape(file), vim.fn.shellescape(top),
            vim.fn.shellescape(top), params.stop_time
          ) },
          components = { "default" },
        }
      end,
      params = {
        top = { type = "string", default = "", desc = "Top entity name (padrão: nome do arquivo)" },
        stop_time = { type = "string", default = "1us", desc = "Stop time (ex: 1us, 100ns)" },
      },
      condition = { filetype = { "vhdl" } },
    })

    overseer.register_template({
      name = "HDL QuestaSim Run",
      builder = function(params)
        local top = (params.top and params.top ~= "") and params.top or vim.fn.expand("%:t:r")
        return {
          cmd = { "vsim", "-c", "-do",
            string.format("vlog %%s; vsim -c %%s; run -all; quit -f", top) },
          components = { "default" },
        }
      end,
      params = { top = { type = "string", default = "", desc = "Top module/entity name" } },
      condition = { callback = function() return vim.fn.executable("vsim") == 1 end },
    })

    overseer.register_template({
      name = "HDL UVM Run (VCS)",
      builder = function()
        return {
          cmd = { "bash", "-c", string.format(
            "vcs -sverilog -ntb_opts uvm +incdir+$UVM_HOME %s && ./simv",
            vim.fn.shellescape(vim.fn.expand("%:p"))
          ) },
          components = { "default" },
        }
      end,
      condition = {
        filetype = { "systemverilog" },
        callback = function() return vim.fn.executable("vcs") == 1 end,
      },
    })
  end,
}