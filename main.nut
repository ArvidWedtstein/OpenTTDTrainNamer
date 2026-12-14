class TrainCityNamer extends GSController {
    last_signatures = {};
    last_assigned_names = {};

    function Start() {
        GSLog.Info("TrainCityNamer started!");
        while (true) {
            this.UpdateAllVehicles();
            this.Sleep(74); // Checks roughly once per in-game day
        }
    }

    function UpdateAllVehicles() {
        local cfg = {
            route_style   = GSController.GetSetting("route_style"),
            cargo_style   = GSController.GetSetting("cargo_style"),
            cargo_pos     = GSController.GetSetting("cargo_pos"),
            num_style     = GSController.GetSetting("num_style"),
            vehicle_scope = GSController.GetSetting("vehicle_scope")
        };


        for (local c = GSCompany.COMPANY_FIRST; c <= GSCompany.COMPANY_LAST; c++) {
            if (GSCompany.ResolveCompanyID(c) == GSCompany.COMPANY_INVALID) continue;

            local mode = GSCompanyMode(c);
            local vehicles = GSVehicleList();

            local used_numbers = {};
            local needs_update = [];

            // Pass 1: Identify each vehicle's route signature, skip custom names, and lock valid numbers
            foreach (v, _ in vehicles) {
                local vtype = GSVehicle.GetVehicleType(v);
                if (!this.ShouldRenameType(vtype, cfg.vehicle_scope)) continue;

                local route_info = this.GetRouteCities(v);
                if (route_info == null) continue;

                local cargo_info = (cfg.cargo_style != 0) ? this.GetPrimaryCargo(v) : null;
                local route_sig = this.BuildRouteSignature(route_info.first, route_info.last, cargo_info, cfg);
                if (!(route_sig in used_numbers)) used_numbers[route_sig] <- {};

                local current_name = GSVehicle.GetName(v);

                // Protect manually renamed vehicles
                if (v in this.last_assigned_names && current_name != this.last_assigned_names[v]) {
                    local custom_num = this.ExtractTrailingNumber(current_name);
                    if (custom_num != null) used_numbers[route_sig][custom_num] <- true;
                    continue;
                }

                local sig_matches = (v in this.last_signatures) && (this.last_signatures[v] == route_sig);
                local num = this.ExtractTrailingNumber(current_name);

                if (sig_matches && num != null && !(num in used_numbers[route_sig])) {
                    used_numbers[route_sig][num] <- true;
                } else {
                    needs_update.append({
                        id = v,
                        sig = route_sig,
                        first = route_info.first,
                        last = route_info.last,
                        cargo = cargo_info,
                        cur = current_name
                    });
                }
            }

            // Pass 2: Assign the lowest available number (1, 2, 3...) and format within 31 chars
            foreach (item in needs_update) {
                local taken = used_numbers[item.sig];
                local next_num = 1;
                while (next_num in taken) {
                    next_num++;
                }

                taken[next_num] <- true;
                local target_name = this.FormatFinalName(item.first, item.last, item.cargo, cfg, next_num);

                if (item.cur != target_name) {
                    local ok = GSVehicle.SetName(item.id, target_name);
                    if (ok) {
                        GSLog.Info("Renamed '" + item.cur + "' -> '" + target_name + "'");
                    } else {
                        GSLog.Error("Failed to rename '" + item.cur + "' to '" + target_name + "': " + GSError.GetLastErrorString());
                    }
                }
                this.last_signatures[item.id] <- item.sig;
                this.last_assigned_names[item.id] <- target_name;
            }
        }
    }

    function ExtractTrailingNumber(name) {
        // Extracts digits at the end of "... 1", "... #1", "... (1)", or "... 01"
        local end_idx = name.len() - 1;
        if (end_idx < 0) return null;
        if (name[end_idx] == ')') end_idx--;

        local start_idx = end_idx;
        while (start_idx >= 0 && name[start_idx] >= '0' && name[start_idx] <= '9') {
            start_idx--;
        }
        if (start_idx == end_idx) return null; // No digits found

        local digits = name.slice(start_idx + 1, end_idx + 1);
        return digits.tointeger();
    }

    function FormatNumberSuffix(num, num_style) {
        if (num_style == 1) return " #" + num;
        if (num_style == 2) return " (" + num + ")";
        if (num_style == 3) return (num < 10 ? " 0" : " ") + num;
        return " " + num;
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

    function GetPrimaryCargo(vehicle_id) {
        local best_cargo = -1;
        local max_cap = 0;
        local cargos = GSCargoList();

        foreach (cargo_id, _ in cargos) {
            local cap = GSVehicle.GetCapacity(vehicle_id, cargo_id);
            if (cap > max_cap) {
                max_cap = cap;
                best_cargo = cargo_id;
            }
        }

        if (best_cargo == -1) return null;
        return {
            name = GSCargo.GetName(best_cargo),
            label = GSCargo.GetCargoLabel(best_cargo)
        };
    }

    function BuildRouteSignature(first_town, last_town, cargo_info, cfg) {
        local c_id = (cargo_info != null) ? cargo_info.label : "NONE";
        return cfg.route_style + "|" + cfg.cargo_style + "|" + cfg.cargo_pos + "|" + cfg.num_style + "|" + first_town + "|" + last_town + "|" + c_id;
    }

    function BuildCargoTag(cargo_info, cargo_style, force_short) {
        if (cargo_info == null || cargo_style == 0) return "";
        if (cargo_style == 2 || force_short) {
            return (cargo_style == 3) ? ("(" + cargo_info.label + ")") : ("[" + cargo_info.label + "]");
        }
        if (cargo_style == 3) return "(" + cargo_info.name + ")";
        return "[" + cargo_info.name + "]";
    }

    function BuildBaseName(first_town, last_town, cargo_tag, cfg) {
        local route_str = "";
        if (cfg.route_style == 2) {
            route_str = last_town;
        } else if (first_town == last_town) {
            route_str = first_town + " Local";
        } else if (cfg.route_style == 1) {
            route_str = first_town + " -> " + last_town;
        } else if (cfg.route_style == 3) {
            route_str = first_town + " / " + last_town;
        } else {
            route_str = first_town + " - " + last_town;
        }

        if (cargo_tag == "") return route_str;
        if (cfg.cargo_pos == 1) return cargo_tag + " " + route_str;
        return route_str + " " + cargo_tag;
    }

    function FormatFinalName(first_town, last_town, cargo_info, cfg, num) {
        local num_str = this.FormatNumberSuffix(num, cfg.num_style);
        local max_base_len = 31 - num_str.len();

        // Step 1: Try preferred cargo display
        local cargo_tag = this.BuildCargoTag(cargo_info, cfg.cargo_style, false);
        local base = this.BuildBaseName(first_town, last_town, cargo_tag, cfg);

        // Step 2: If > 31 chars, fall back to 4-letter cargo label (e.g. [PASS])
        if (base.len() > max_base_len && cargo_info != null && cfg.cargo_style != 0) {
            cargo_tag = this.BuildCargoTag(cargo_info, cfg.cargo_style, true);
            base = this.BuildBaseName(first_town, last_town, cargo_tag, cfg);
        }

        // Step 3: If still > 31 chars, trim town names proportionally so cargo tag + number stay intact
        if (base.len() > max_base_len) {
            local overhead = base.len() - first_town.len() - (cfg.route_style == 2 ? 0 : last_town.len());
            local avail = max_base_len - overhead;
            if (avail >= 6) {
                if (cfg.route_style == 2) {
                    base = this.BuildBaseName(first_town, last_town.slice(0, avail), cargo_tag, cfg);
                } else if (first_town == last_town) {
                    base = this.BuildBaseName(first_town.slice(0, avail), last_town.slice(0, avail), cargo_tag, cfg);
                } else {
                    local half = avail / 2;
                    local f_short = first_town.len() > half ? first_town.slice(0, half) : first_town;
                    local rem = avail - f_short.len();
                    local l_short = last_town.len() > rem ? last_town.slice(0, rem) : last_town;
                    base = this.BuildBaseName(f_short, l_short, cargo_tag, cfg);
                }
            } else {
                base = base.slice(0, max_base_len);
            }
        }

        return base + num_str;
    }

    function Save() {
        return {
            saved_sigs = this.last_signatures,
            saved_names = this.last_assigned_names
        };
    }

    function Load(version, data) {
        if ("saved_sigs" in data) this.last_signatures = data.saved_sigs;
        if ("saved_names" in data) this.last_assigned_names = data.saved_names;
    }
}