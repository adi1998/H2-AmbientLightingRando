modutil.mod.Path.Wrap("StartNewRun", function (base, ...)
    mod.ClearCache()
    return base(...)
end)