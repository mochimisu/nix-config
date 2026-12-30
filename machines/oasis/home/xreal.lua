function()
  local main_output = "eDP-1"
  local xreal_output = "DP-1"

  local function xreal_connected()
    local dp = hl.get_monitor(xreal_output)
    return dp ~= nil and not dp.description:find("Dell AW3423DW", 1, true)
  end

  local function main_on()
    hl.monitor({
      output = main_output,
      mode = "2560x1600@180",
      position = "0x0",
      scale = 1.25,
    })
  end

  local function both_on()
    main_on()
    hl.monitor({
      output = xreal_output,
      mode = "1920x1080@120",
      position = "2048x0",
      scale = 1,
    })
  end

  local function glasses_only()
    hl.monitor({
      output = xreal_output,
      mode = "1920x1080@120",
      position = "0x0",
      scale = 1,
    })
    hl.monitor({
      output = main_output,
      disabled = true,
    })
  end

  local action = "@action@"

  if not xreal_connected() then
    _G.oasis_xreal_glasses_only = false
    main_on()
    return
  end

  if action == "toggle" then
    _G.oasis_xreal_glasses_only = not _G.oasis_xreal_glasses_only
  end

  if _G.oasis_xreal_glasses_only then
    glasses_only()
  else
    both_on()
  end
end
