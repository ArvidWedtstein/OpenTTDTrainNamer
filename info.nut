class TrainCityNamerInfo extends GSInfo {
    function GetAuthor()      { return "Arvid"; }
    function GetName()        { return "Train City Namer"; }
    function GetDescription() { return "Automatically names vehicles after their order cities and primary cargo."; }
    function GetVersion()     { return 2; }
    function GetDate()        { return "2026-12-11"; }
    function CreateInstance() { return "TrainCityNamer"; }
    function GetShortName()   { return "TCNM"; }
    function GetAPIVersion()  { return "14"; }

    function GetSettings() {
        AddSetting({
            name = "route_style",
            description = "Route style",
            easy_value = 0, medium_value = 0, hard_value = 0, custom_value = 0,
            flags = CONFIG_INGAME,
            min_value = 0, max_value = 3, step_size = 1
        });
        AddLabels("route_style", {
            _0 = "Start - End",
            _1 = "Start -> End",
            _2 = "End Only",
            _3 = "Start / End"
        });
        
        AddSetting({
            name = "cargo_style",
            description = "Cargo display",
            easy_value = 1, medium_value = 1, hard_value = 1, custom_value = 1,
            flags = CONFIG_INGAME,
            min_value = 0, max_value = 3, step_size = 1
        });
        AddLabels("cargo_style", {
            _0 = "Hidden",
            _1 = "[Cargo] (auto-shortens if long)",
            _2 = "[CARG] (4-letter code)",
            _3 = "(Cargo)"
        });

        AddSetting({
            name = "cargo_pos",
            description = "Cargo position",
            easy_value = 0, medium_value = 0, hard_value = 0, custom_value = 0,
            flags = CONFIG_INGAME,
            min_value = 0, max_value = 1, step_size = 1
        });
        AddLabels("cargo_pos", {
            _0 = "After route (Start - End [Cargo])",
            _1 = "Before route ([Cargo] Start - End)"
        });

        AddSetting({
            name = "num_style",
            description = "Vehicle number format",
            easy_value = 0, medium_value = 0, hard_value = 0, custom_value = 0,
            flags = CONFIG_INGAME,
            min_value = 0, max_value = 3, step_size = 1
        });
        AddLabels("num_style", {
            _0 = "1  (Route 1)",
            _1 = "#1 (Route #1)",
            _2 = "(1) (Route (1))",
            _3 = "01 (Route 01)"
        });

        AddSetting({
            name = "vehicle_scope",
            description = "Vehicles to rename",
            easy_value = 0, medium_value = 0, hard_value = 0, custom_value = 0,
            flags = CONFIG_INGAME,
            min_value = 0, max_value = 2, step_size = 1
        });
        AddLabels("vehicle_scope", {
            _0 = "Trains only",
            _1 = "Trains & Road Vehicles",
            _2 = "All Vehicles (Trains, Road, Ships, Planes)"
        });
    }
}

RegisterGS(TrainCityNamerInfo());