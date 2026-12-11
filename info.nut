class TrainCityNamerInfo extends GSInfo {
    function GetAuthor()      { return "Custom"; }
    function GetName()        { return "Train City Namer"; }
    function GetDescription() { return "Automatically names vehicles after their order cities and primary cargo."; }
    function GetVersion()     { return 2; }
    function GetDate()        { return "2026-12-11"; }
    function CreateInstance() { return "TrainCityNamer"; }
    function GetShortName()   { return "TCNM"; }
    function GetAPIVersion()  { return "14"; }

    function GetSettings() {
        AddSetting({
            name = "include_cargo",
            description = "Include primary cargo in vehicle name (e.g. [Coal])",
            easy_value = 1, medium_value = 1, hard_value = 1, custom_value = 1,
            flags = CONFIG_BOOLEAN | CONFIG_INGAME
        });

        AddSetting({
            name = "name_format",
            description = "Naming format",
            easy_value = 0, medium_value = 0, hard_value = 0, custom_value = 0,
            flags = CONFIG_INGAME,
            min_value = 0, max_value = 2, step_size = 1
        });
        AddLabels("name_format", {
            _0 = "Start - End [Cargo] #",
            _1 = "[Cargo] Start - End #",
            _2 = "End Only [Cargo] #"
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