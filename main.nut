class TrainCityNamer extends GSController {
    last_signatures = {};

    function Start() {
        while (true) {
            this.UpdateAllVehicles();
            this.Sleep(74); // Checks roughly once per in-game day
        }
    }

    function UpdateAllVehicles() {
        local include_cargo = GSController.GetSetting("include_cargo") == 1;
        local name_format   = GSController.GetSetting("name_format");
        local vehicle_scope = GSController.GetSetting("vehicle_scope");

        local group_counts = {};

        for (local c = GSCompany.COMPANY_FIRST; c <= GSCompany.COMPANY_LAST; c++) {
            if (GSCompany.ResolveCompanyID(c) == GSCompany.COMPANY_INVALID) continue;

            local mode = GSCompanyMode(c);
            local vehicles = GSVehicleList();

            foreach (v, _ in vehicles) {
                local vtype = GSVehicle.GetVehicleType(v);
                if (!this.ShouldRenameType(vtype, vehicle_scope)) continue;

                local route_info = this.GetRouteCities(v);
                if (route_info == null) continue;

                local cargo_tag = "";
                if (include_cargo) {
                    local cargo_name = this.GetPrimaryCargoName(v);
                    if (cargo_name != null) cargo_tag = "[" + cargo_name + "]";
                }

                local base_name = this.BuildBaseName(route_info.first, route_info.last, cargo_tag, name_format);

                if (!(base_name in group_counts)) group_counts[base_name] <- 0;
                group_counts[base_name] += 1;

                local target_name = base_name + " " + group_counts[base_name];
                local current_name = GSVehicle.GetName(v);

                // Re-evaluate if route, cargo, or setting format changed
                if (!(v in this.last_signatures) || this.last_signatures[v] != base_name) {
                    if (current_name != target_name) {
                        GSVehicle.SetName(v, target_name);
                    }
                    this.last_signatures[v] <- base_name;
                }
            }
        }
    }

    function ShouldRenameType(vtype, scope) {
        if (scope == 0) return vtype == GSVehicle.VT_RAIL;
        if (scope == 1) return vtype == GSVehicle.VT_RAIL || vtype == GSVehicle.VT_ROAD;
        return true;
    }

    function GetRouteCities(vehicle_id) {
        local order_count = GSOrder.GetOrderCount(vehicle_id);
        if (order_count == 0) return null;

        local first_town = null;
        local last_town = null;

        for (local i = 0; i < order_count; i++) {
            if (GSOrder.IsGotoStationOrder(vehicle_id, i)) {
                local tile = GSOrder.GetOrderDestination(vehicle_id, i);
                local station_id = GSStation.GetStationID(tile);
                if (GSStation.IsValidStation(station_id)) {
                    local town_id = GSStation.GetNearestTown(station_id);
                    local town_name = GSTown.GetName(town_id);
                    if (first_town == null) first_town = town_name;
                    last_town = town_name;
                }
            }
        }

        if (first_town == null) return null;
        return { first = first_town, last = last_town };
    }

    function GetPrimaryCargoName(vehicle_id) {
        local best_cargo = -1;
        local max_cap = 0;
        local cargos = GSCargoList();

        // Check total capacity across the whole train/consist for each cargo type
        foreach (cargo_id, _ in cargos) {
            local cap = GSVehicle.GetCapacity(vehicle_id, cargo_id);
            if (cap > max_cap) {
                max_cap = cap;
                best_cargo = cargo_id;
            }
        }

        if (best_cargo == -1) return null;
        return GSCargo.GetName(best_cargo);
    }

    function BuildBaseName(first_town, last_town, cargo_tag, format_id) {
        local route_str = (first_town == last_town) ? (first_town + " Local") : (first_town + " - " + last_town);
        if (format_id == 2) route_str = last_town;

        if (cargo_tag == "") return route_str;
        if (format_id == 1) return cargo_tag + " " + route_str;
        return route_str + " " + cargo_tag;
    }

    function Save() { return { saved_sigs = this.last_signatures }; }
    function Load(version, data) {
        if ("saved_sigs" in data) this.last_signatures = data.saved_sigs;
    }
}