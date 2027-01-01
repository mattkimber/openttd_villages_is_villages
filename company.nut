class Company 
{
    bank_bal_last_year = 0;
    loan_last_year = 0;
    id = -1;

    last_tax_bill = 0;
    last_dividend_bill = 0;
    last_dividend_rate = 0;

    current_dividend_rate = 0;

    current_story_page = null;
    current_story_page_year = null;

    vehicle_profit = null;
    total_vehicle_profit = 0;
    last_income_process_year = 0;

    ship_punishment_stage = 0;
    aircraft_punishment_stage = 0;

    station_list = null;
    station_punishment_stage = null;
    current_processed_station = 0;

    total_vehicles = 0;
    num_vehicles = null;

    last_station_check_complete_tick = -32768; 

    constructor(id, bank_bal, loan, dividend_rate, current_story_page, current_story_page_year,
                    ship_punishment_stage, aircraft_punishment_stage, station_punishment_stage)
    {
        this.bank_bal_last_year = bank_bal;
        this.loan_last_year = loan;
        this.id = id;
        this.current_dividend_rate = dividend_rate;
        this.current_story_page = current_story_page;
        this.current_story_page_year = current_story_page_year;
        this.ship_punishment_stage = ship_punishment_stage;
        this.aircraft_punishment_stage = aircraft_punishment_stage;
        this.station_list = [];
        this.station_punishment_stage = station_punishment_stage;
        this.total_vehicles = 0;

        this.vehicle_profit = {
            [GSVehicle.VT_RAIL] = 0,
            [GSVehicle.VT_ROAD] = 0,
            [GSVehicle.VT_WATER] = 0,
            [GSVehicle.VT_AIR] = 0
        };

        this.num_vehicles = {
            [GSVehicle.VT_RAIL] = 0,
            [GSVehicle.VT_ROAD] = 0,
            [GSVehicle.VT_WATER] = 0,
            [GSVehicle.VT_AIR] = 0
        };
    }

    function GetSaveData()
    {
        return { 
            bank_bal = this.bank_bal_last_year, 
            loan = this.loan_last_year, 
            dividend_rate = this.current_dividend_rate, 
            id = this.id 
            current_story_page = this.current_story_page,
            current_story_page_year = this.current_story_page_year,
            ship_punishment_stage = this.ship_punishment_stage,
            aircraft_punishment_stage = this.aircraft_punishment_stage,
            station_punishment_stage = this.station_punishment_stage
        };
    }

    function GetLastTaxBill()
    {
        return this.last_tax_bill;
    }

    function GetLastDividendBill()
    {
        return this.last_dividend_bill;
    }

        function GetLastDividendRate()
    {
        return this.last_dividend_rate;
    }

    function GetID()
    {
        return this.id;
    }

    function GetLoan()
    {
        local mode = GSCompanyMode(id);
        return GSCompany.GetLoanAmount();
        mode = null;
    }

    function ApplyInfrastructureCost()
    {
        if(GSCompany.ResolveCompanyID(this.id) == GSCompany.COMPANY_INVALID) {
            GSLog.Error("Attempt to resolve infrastructure costs for invalid company");
            return;
        }

        local infrastructure_cost = 
            GSInfrastructure.GetMonthlyInfrastructureCosts(this.id, GSInfrastructure.INFRASTRUCTURE_RAIL)
            + GSInfrastructure.GetMonthlyInfrastructureCosts(this.id, GSInfrastructure.INFRASTRUCTURE_SIGNALS)
            + GSInfrastructure.GetMonthlyInfrastructureCosts(this.id, GSInfrastructure.INFRASTRUCTURE_ROAD)
            + GSInfrastructure.GetMonthlyInfrastructureCosts(this.id, GSInfrastructure.INFRASTRUCTURE_CANAL)
            + GSInfrastructure.GetMonthlyInfrastructureCosts(this.id, GSInfrastructure.INFRASTRUCTURE_STATION)
            + GSInfrastructure.GetMonthlyInfrastructureCosts(this.id, GSInfrastructure.INFRASTRUCTURE_AIRPORT);

        local infrastructure_addon = pow(infrastructure_cost, GSController.GetSetting("infrastructure_cost_exponent").tofloat() / 100) - infrastructure_cost;

        GSCompany.ChangeBankBalance(this.id, -infrastructure_addon.tointeger(), GSCompany.EXPENSES_PROPERTY, GSMap.TILE_INVALID);
    }

    function GetIncomeByTransportType()
    {
        if(GSDate.GetYear(GSDate.GetCurrentDate()) == this.last_income_process_year) {
            return;
        }

        local vehicle_types = [GSVehicle.VT_RAIL, GSVehicle.VT_ROAD, GSVehicle.VT_WATER, GSVehicle.VT_AIR];
        local mode = GSCompanyMode(id);

        this.total_vehicle_profit = 0;
        this.total_vehicles = 0;

        foreach(vehicle_type in vehicle_types) {
            local vehicle_list = GSVehicleList();
            vehicle_list.Valuate(GSVehicle.GetVehicleType);
            vehicle_list.KeepValue(vehicle_type);

            vehicle_list.Valuate(GSVehicle.GetProfitLastYear);

            this.vehicle_profit[vehicle_type] = 0;
            this.num_vehicles[vehicle_type] = 0;
            foreach(item, value in vehicle_list) {
                this.vehicle_profit[vehicle_type] += value;
                this.num_vehicles[vehicle_type]++;
                this.total_vehicles++;
            }

            this.total_vehicle_profit += this.vehicle_profit[vehicle_type];
        }


        mode = null;
        last_income_process_year = GSDate.GetYear(GSDate.GetCurrentDate());
    }

    function DecrementStages() {
        if(this.ship_punishment_stage > 0) {
            ship_punishment_stage--;
        }

        if(this.aircraft_punishment_stage > 0) {
            aircraft_punishment_stage--;
        }
    }

    function GetRoughYear() 
    {
        local new_page = GSStoryPage.New(GSCompany.COMPANY_INVALID, "");
        local calendar_date = GSStoryPage.GetDate(new_page);
        GSStoryPage.Remove(new_page);
        return GSDate.GetYear(calendar_date) - 30;
    }

    function GetAircraftObjection()
    {
        local rough_year = GetRoughYear();

        if(rough_year < 1850) {
            return GSText(GSText.STR_AIRCRAFT_OBJECT_1850);
        }

        if(rough_year < 1900) {
            return GSText(GSText.STR_AIRCRAFT_OBJECT_1900);
        }

        if(rough_year < 1920) {
            return GSText(GSText.STR_AIRCRAFT_OBJECT_1920);
        }
        
        if(rough_year < 1960) {
            return GSText(GSText.STR_AIRCRAFT_OBJECT_1960);
        }

        if(rough_year < 1990) {
            return GSText(GSText.STR_AIRCRAFT_OBJECT_1990);
        }

        return GSText(GSText.STR_AIRCRAFT_OBJECT_2010);
    }


    function GetShipObjection()
    {
        local rough_year = GetRoughYear();

        if(rough_year < 1870) {
            return GSText(GSText.STR_SHIP_OBJECT_1870);
        }

        if(rough_year < 1920) {
            return GSText(GSText.STR_SHIP_OBJECT_1920);
        }

        if(rough_year < 1950) {
            return GSText(GSText.STR_SHIP_OBJECT_1950);
        }
        
        if(rough_year < 1980) {
            return GSText(GSText.STR_SHIP_OBJECT_1980);
        }

        return GSText(GSText.STR_SHIP_OBJECT_2010);
    }

    function GroundVehicles(vehicle_type, message, id_base)
    {
        local mode = GSCompanyMode(id);
        local all_grounded = true;
        local total = 0;
        local in_depot = 0;

        local vehicle_list = GSVehicleList();
        vehicle_list.Valuate(GSVehicle.GetVehicleType);
        vehicle_list.KeepValue(vehicle_type);

        foreach(vehicle, _ in vehicle_list) {
            total++;
            if(!GSVehicle.IsStoppedInDepot(vehicle)) {
                GSVehicle.SendVehicleToDepot(vehicle);
                all_grounded = false;
            } else {
                in_depot++;
            }
        }

        mode = null;


        if(!all_grounded) {
            GSGoal.CloseQuestion(id_base + this.id);
            GSGoal.Question(id_base + this.id, this.id, GSText(message, in_depot, total), GSGoal.QT_WARNING, GSGoal.BUTTON_OK);
        }

        return all_grounded;
    }

    function ApplyShipFine(news_string, story_string)
    {
        local fine_stage = ((this.ship_punishment_stage - 18) / 12) + 1;
        local fine_amount = (this.vehicle_profit[GSVehicle.VT_WATER] / 10) * fine_stage;
        GSCompany.ChangeBankBalance(this.id, -fine_amount, GSCompany.EXPENSES_SHIP_RUN, GSMap.TILE_INVALID);

        ShowCompanyNews(GSText(news_string, 
            this.id, 
            fine_amount, 
            GetShipObjection()));
        
        GSStoryPage.NewElement(
                this.current_story_page, 
                GSStoryPage.SPET_TEXT, 
                0, 
                GSText(story_string, fine_amount));
    }

    function ApplyShipPunishment()
    {
        switch(this.ship_punishment_stage) {
            case 3:
                // early warning message
                GSGoal.Question(0, this.id, GSText(GSText.STR_SHIP_EARLY_WARNING), GSGoal.QT_INFORMATION, GSGoal.BUTTON_OK);
                break;
            case 9:
                // late warning message
                GSGoal.Question(0, this.id, GSText(GSText.STR_SHIP_LATE_WARNING), GSGoal.QT_WARNING, GSGoal.BUTTON_OK);
                break;
            case 18: case 30: case 42: case 54: case 66:
            case 78: case 90: case 102: case 114: case 126:
                // escalating fines
                ApplyShipFine(GSText.STR_SHIP_FINE, GSText.STR_SHIP_STORY_FINED);
                break;
            case 48: case 96:
                GSGoal.Question(0, this.id, GSText(GSText.STR_SHIP_URGENT_WARNING, GSController.GetSetting("max_ship_income")), GSGoal.QT_WARNING, GSGoal.BUTTON_OK);
                break;
            case 120:
                // ship ground warning
                GSGoal.Question(0, this.id, GSText(GSText.STR_SHIP_GROUND_WARNING), GSGoal.QT_WARNING, GSGoal.BUTTON_OK);
                break;
            case 138:
                ApplyShipFine(GSText.STR_SHIP_FINE, GSText.STR_SHIP_STORY_FINED);

                // announce ship grounding
                ShowCompanyNews(GSText(GSText.STR_SHIP_GROUNDED, this.id));
                
                GSStoryPage.NewElement(
                        this.current_story_page, 
                        GSStoryPage.SPET_TEXT, 
                        0, 
                        GSText(GSText.STR_SHIP_STORY_GROUNDED));

                break;
        }

        if(this.ship_punishment_stage >= 138) {
            local all_grounded = GroundVehicles(GSVehicle.VT_WATER, GSText.STR_SHIP_ALERT_GROUNDED, 1024);

            if(!all_grounded && this.ship_punishment_stage >= 150 && this.ship_punishment_stage % 3 == 0) {
                GSGoal.Question(0, this.id, GSText(GSText.STR_SHIP_FINAL_WARNING), GSGoal.QT_WARNING, GSGoal.BUTTON_OK);
            }

            if(!all_grounded && this.ship_punishment_stage >= 162 && this.ship_punishment_stage % 2 == 0) {
                ApplyShipFine(GSText.STR_SHIP_GROUND_FINE, GSText.STR_SHIP_STORY_GROUND_FINED);
            }
        }
    }

    function ApplyAircraftFine(news_string, story_string)
    {
        local fine_stage = ((this.aircraft_punishment_stage - 18) / 12) + 1;
        local fine_amount = (this.vehicle_profit[GSVehicle.VT_AIR] / 10) * fine_stage;
        GSCompany.ChangeBankBalance(this.id, -fine_amount, GSCompany.EXPENSES_AIRCRAFT_RUN, GSMap.TILE_INVALID);

        ShowCompanyNews(GSText(news_string, 
            this.id, 
            fine_amount, 
            GetAircraftObjection()));
        
        GSStoryPage.NewElement(
                this.current_story_page, 
                GSStoryPage.SPET_TEXT, 
                0, 
                GSText(story_string, fine_amount));
    }

    function ApplyAircraftPunishment()
    {
        switch(this.aircraft_punishment_stage) {
            case 3:
                // early warning message
                GSGoal.Question(0, this.id, GSText(GSText.STR_AIRCRAFT_EARLY_WARNING), GSGoal.QT_INFORMATION, GSGoal.BUTTON_OK);
                break;
            case 9:
                // late warning message
                GSGoal.Question(0, this.id, GSText(GSText.STR_AIRCRAFT_LATE_WARNING), GSGoal.QT_WARNING, GSGoal.BUTTON_OK);
                break;
            case 18: case 30: case 42: case 54: case 66:
            case 78: case 90: case 102: case 114: case 126:
                // escalating fines
                ApplyAircraftFine(GSText.STR_AIRCRAFT_FINE, GSText.STR_AIRCRAFT_STORY_FINED);
                break;
            case 48: case 96:
                GSGoal.Question(0, this.id, GSText(GSText.STR_AIRCRAFT_URGENT_WARNING, GSController.GetSetting("max_aircraft_income")), GSGoal.QT_WARNING, GSGoal.BUTTON_OK);
                break;
            case 120:
                // ship ground warning
                GSGoal.Question(0, this.id, GSText(GSText.STR_AIRCRAFT_GROUND_WARNING), GSGoal.QT_WARNING, GSGoal.BUTTON_OK);
                break;
            case 138:
                ApplyAircraftFine(GSText.STR_AIRCRAFT_FINE, GSText.STR_AIRCRAFT_STORY_FINED);

                // announce ship grounding
                ShowCompanyNews(GSText(GSText.STR_AIRCRAFT_GROUNDED, this.id));
                
                GSStoryPage.NewElement(
                        this.current_story_page, 
                        GSStoryPage.SPET_TEXT, 
                        0, 
                        GSText(GSText.STR_AIRCRAFT_STORY_GROUNDED));

                break;
        }

        if(this.aircraft_punishment_stage >= 138) {
            local all_grounded = GroundVehicles(GSVehicle.VT_AIR, GSText.STR_AIRCRAFT_ALERT_GROUNDED, 2048);

            if(!all_grounded && this.aircraft_punishment_stage >= 150 && this.aircraft_punishment_stage % 3 == 0) {
                GSGoal.Question(0, this.id, GSText(GSText.STR_AIRCRAFT_FINAL_WARNING), GSGoal.QT_WARNING, GSGoal.BUTTON_OK);
            }

            if(!all_grounded && this.aircraft_punishment_stage >= 162 && this.aircraft_punishment_stage % 2 == 0) {
                ApplyAircraftFine(GSText.STR_AIRCRAFT_GROUND_FINE, GSText.STR_AIRCRAFT_STORY_GROUND_FINED);
            }
        }
    }

    function ApplyTransportDiversity()
    {
        GetIncomeByTransportType()

        // Profits ignored until the company is established
        if(this.total_vehicle_profit < 100000 || 
            this.total_vehicles < 10 ||
            (this.num_vehicles[GSVehicle.VT_AIR] < 5 && this.num_vehicles[GSVehicle.VT_WATER] < 5)) {
            DecrementStages();
            return;
        }
        
        if(GSController.GetSetting("max_ship_income") < 100 && this.vehicle_profit[GSVehicle.VT_WATER] / (this.total_vehicle_profit / 100) > GSController.GetSetting("max_ship_income")) {
            this.ship_punishment_stage++;
            ApplyShipPunishment();
        }
        else if(this.ship_punishment_stage > 0) {
            ship_punishment_stage--;
        }

        if(GSController.GetSetting("max_aircraft_income") < 100 && this.vehicle_profit[GSVehicle.VT_AIR] / (this.total_vehicle_profit / 100) > GSController.GetSetting("max_aircraft_income")) {
            this.aircraft_punishment_stage++;
            ApplyAircraftPunishment();
        }
        else if(this.aircraft_punishment_stage > 0) {
            this.aircraft_punishment_stage--;
        }
    }

    function ApplyTax()
    {
        local bank_bal_this_year = GSCompany.GetBankBalance(this.id);
        local loan_this_year = this.GetLoan();

        local profit = (bank_bal_this_year - loan_this_year) - (bank_bal_last_year - loan_last_year);
        local tax = (profit * GSController.GetSetting("corp_tax_level")) / 100;

        if(tax > 0) {
            GSCompany.ChangeBankBalance(this.id, -tax, GSCompany.EXPENSES_OTHER, GSMap.TILE_INVALID);
            this.last_tax_bill = tax;
        } else {
            this.last_tax_bill = 0;
        }

        this.loan_last_year = loan_this_year;
    }

    function ApplyDividends()
    {
        if(GSController.GetSetting("dividend_max") == 0) return;

        local total_expenses = 0;
        local cash_balance = GSCompany.GetBankBalance(this.id) - this.GetLoan();
        
        for(local i = GSCompany.CURRENT_QUARTER + 1; i <= GSCompany.CURRENT_QUARTER + 4; i++) {
            if(i <= GSCompany.EARLIEST_QUARTER) {
                total_expenses -= GSCompany.GetQuarterlyExpenses(this.id, i);
            }
        }
        
        local dividend_cash_floor = GSController.GetSetting("dividend_floor") + ((total_expenses * GSController.GetSetting("dividend_costs_quarters")) / 4);

        if(cash_balance < dividend_cash_floor) {
            this.last_dividend_bill = 0;
            this.last_dividend_rate = 0;
            this.current_dividend_rate -= GSController.GetSetting("dividend_growth");
            return;
        }

        if(this.current_dividend_rate < GSController.GetSetting("dividend_start")) this.current_dividend_rate = GSController.GetSetting("dividend_start");

        local dividend = ((cash_balance - dividend_cash_floor) * this.current_dividend_rate) / 100;

        local effective_dividend_rate = (dividend * 100) / GSCompany.GetQuarterlyCompanyValue(this.id, GSCompany.CURRENT_QUARTER);
        this.last_dividend_rate = effective_dividend_rate;

        GSCompany.ChangeBankBalance(this.id, -dividend, GSCompany.EXPENSES_OTHER, GSMap.TILE_INVALID);
        if(dividend > 0) {
            this.last_dividend_bill = dividend;
            this.GrowCompanyHomeTown(dividend);
        } else {
            this.last_dividend_bill = 0;
        }

        this.current_dividend_rate += GSController.GetSetting("dividend_growth");
        if(this.current_dividend_rate >= GSController.GetSetting("dividend_max")) this.current_dividend_rate = GSController.GetSetting("dividend_max");
    }

    function GrowCompanyHomeTown(dividend) {

        local houses_per_dividend =  GSController.GetSetting("houses_per_dividend");
        local houses = (((houses_per_dividend) * (dividend / 100000)) / 10);

        if (houses <= 0)
        {
            return;
        }

        // Find the company's HQ
        local hq_location = GSCompany.GetCompanyHQ(this.id);
        if(hq_location != GSMap.TILE_INVALID) {
            local town = GSTile.GetClosestTown(hq_location);
            GSTown.ExpandTown(town, houses);
        }
    }

    function ShowCompanyNews(text)
    {
        if(GSCompany.GetCompanyHQ(this.id) != GSMap.TILE_INVALID) {
            GSNews.Create(GSNews.NT_GENERAL, text, GSCompany.COMPANY_INVALID, GSNews.NR_TILE, GSCompany.GetCompanyHQ(this.id));
        } else {
            GSNews.Create(GSNews.NT_GENERAL, text, GSCompany.COMPANY_INVALID, GSNews.NR_NONE, 0);
        }
    }

    function ApplyTaxAndDividends(tax_year)
    {
        if(GSCompany.ResolveCompanyID(this.id) == GSCompany.COMPANY_INVALID) {
            GSLog.Error("Attempt to resolve tax for invalid company");
            return;
        }

        ApplyTax();
        ApplyDividends();
        AddCompanyNewsPage(tax_year);

        this.bank_bal_last_year = GSCompany.GetBankBalance(this.id);
    }

    function AddCompanyNewsPage(tax_year)
    {
        if(this.current_story_page == null || this.current_story_page_year  == null || tax_year > this.current_story_page_year + 10) {
            this.current_story_page_year = tax_year - 1; 
            this.current_story_page = GSStoryPage.New(
                this.id, 
                GSText(GSText.STR_HISTORICAL_FINANCES,this.current_story_page_year,this.current_story_page_year+9));
        }

        if(GSController.GetSetting("attempt_to_get_real_economy_year")) {
            GSStoryPage.NewElement(
                this.current_story_page, 
                GSStoryPage.SPET_TEXT, 
                0, 
                GSText(GSText.STR_HISTORY, tax_year - 1, this.last_tax_bill, this.last_dividend_bill, this.last_dividend_rate ));
        } else {
            GSStoryPage.NewElement(
                this.current_story_page, 
                GSStoryPage.SPET_TEXT, 
                0, 
                GSText(GSText.STR_HISTORY_ALT, tax_year - 1, this.last_tax_bill, this.last_dividend_bill, this.last_dividend_rate ));
        }
    }

    function SendStationVehiclesToDepot(station_id, send_all)
    {
        local sent = 0;
        local mode = GSCompanyMode(id);
        foreach(vehicle, _ in GSVehicleList_Station(station_id)) {
            if (send_all || GSBase.RandRange(2) == 0) {
                GSVehicle.SendVehicleToDepot(vehicle);
                sent++;
            }
        }

        return sent;
    }

    function RandomValuator(item)
    {
        return GSBase.Rand();
    }

    function CloseStationAirport(station_id)
    {
        if (GSStation.HasStationType(station_id, GSStation.STATION_AIRPORT) && !GSStation.IsAirportClosed(station_id)) {
            GSStation.OpenCloseAirport(station_id);
        }
    }

    function DestroyStationTiles(station_id, num_tiles)
    {
        local mode = GSCompanyMode(this.id);

        CloseStationAirport(station_id);

        local candidates = GSTileList_StationType(station_id, 
            GSStation.STATION_TRUCK_STOP | GSStation.STATION_BUS_STOP | GSStation.STATION_DOCK );
        
        local destroyed = 0;
        candidates.Valuate(RandomValuator);
        candidates.Sort(GSList.SORT_BY_VALUE, GSList.SORT_ASCENDING);
        foreach(tile, _ in candidates) {

            if(GSTile.DemolishTile(tile)) {
                destroyed++;
            }

            if (destroyed >= num_tiles) {
                return destroyed;
            }
        }

        return destroyed;
    }

    function ProcessStationPunishments()
    {
        local invalid_station_assignments = {};

        foreach(station_id, stage in this.station_punishment_stage) {
            // Safety guard for station ID reuse
            if(!GSStation.IsValidStation(station_id) || GSStation.GetOwner(station_id) != this.id) {
                GSLog.Info("clearing invalid station assignment: " + station_id + " (" + GSStation.GetName(station_id) +")");
                invalid_station_assignments[station_id] <- true;
                continue
            }

            if(stage == 2) {
                GSGoal.CloseQuestion(4096 + station_id);
                GSGoal.Question(4096 + station_id, this.id, GSText(GSText.STR_STATION_SPREAD_WARNING_1, station_id), GSGoal.QT_INFORMATION, GSGoal.BUTTON_GO | GSGoal.BUTTON_IGNORE);
            } 

            if(stage == 4) {
                GSGoal.CloseQuestion(4096 + station_id);
                GSGoal.Question(4096 + station_id, this.id, GSText(GSText.STR_STATION_SPREAD_WARNING_2, station_id), GSGoal.QT_WARNING, GSGoal.BUTTON_GO | GSGoal.BUTTON_IGNORE);
            }

            if(stage >= 6 && stage <= 10 && GSBase.RandRange(2) == 0) {
                GSNews.Create(GSNews.NT_GENERAL, 
                    GSText(GSText.STR_STATION_SPREAD_PROTEST_1, station_id, this.id), 
                    GSCompany.COMPANY_INVALID, 
                    GSNews.NR_STATION, station_id);
            }

            if(stage >= 6 && stage % 12 == 6) {
                GSGoal.CloseQuestion(4096 + station_id);
                GSGoal.Question(4096 + station_id, this.id, GSText(GSText.STR_STATION_SPREAD_WARNING_3, station_id), GSGoal.QT_WARNING, GSGoal.BUTTON_GO | GSGoal.BUTTON_IGNORE);
            }

            if(stage >= 12 && GSBase.RandRange(4) == 0) {
                if (SendStationVehiclesToDepot(station_id, false) > 0) {
                    GSNews.Create(GSNews.NT_GENERAL, 
                        GSText(GSText.STR_STATION_SPREAD_PROTEST_2A, station_id, this.id), 
                        GSCompany.COMPANY_INVALID, 
                        GSNews.NR_STATION, station_id);
                } else {
                    GSNews.Create(GSNews.NT_GENERAL, 
                        GSText(GSText.STR_STATION_SPREAD_PROTEST_2B, station_id, this.id), 
                        GSCompany.COMPANY_INVALID, 
                        GSNews.NR_STATION, station_id);
                }
            } else if(stage >= 24 && GSBase.RandRange(12) == 0) {
                SendStationVehiclesToDepot(station_id, true);

                local destroyed = DestroyStationTiles(station_id, (stage / 24));
                if (destroyed == 0) {
                    GSNews.Create(GSNews.NT_GENERAL, 
                        GSText(GSText.STR_STATION_SPREAD_PROTEST_3A, station_id, GSBase.RandRange(5) + 1), 
                        GSCompany.COMPANY_INVALID, 
                        GSNews.NR_STATION, station_id);
                } else {
                    GSNews.Create(GSNews.NT_GENERAL, 
                        GSText(GSText.STR_STATION_SPREAD_PROTEST_3B, station_id, GSBase.RandRange(15*destroyed) + 1), 
                        GSCompany.COMPANY_INVALID, 
                        GSNews.NR_STATION, station_id);

                    if(this.current_story_page != null) {
                        GSStoryPage.NewElement(
                            this.current_story_page, 
                            GSStoryPage.SPET_TEXT, 
                            0, 
                            GSText(GSText.STR_STORY_PROTEST_DESTRUCTION, destroyed, station_id));
                    }
                }
            }
        }

        foreach(station_id, _ in invalid_station_assignments) {
            delete this.station_punishment_stage[station_id];
        }
    }

    function ProcessNextStation()
    {
        if(this.station_list.len() == 0) {

            // check approx every 20 days
            if(GSController.GetTick() - this.last_station_check_complete_tick < 1480) {
                return;
            }

            local mode = GSCompanyMode(this.id);
            foreach(station, _ in GSStationList(GSStation.STATION_ANY)) {
                station_list.append(station);
            }
            mode = null;

            return;
        }
        
        local station_id = station_list[this.current_processed_station];
        local checker = StationChecker(station_id);
        local has_violation = checker.CheckStation();

        if(has_violation) {
            if(station_id in this.station_punishment_stage) {
                this.station_punishment_stage[station_id]++;
            } else {
                this.station_punishment_stage[station_id] <- (1 - GSBase.RandRange(12));
            }
        } else if(station_id in station_punishment_stage) {
            delete this.station_punishment_stage[station_id];
        }
        
        this.current_processed_station++;
        if(this.current_processed_station >= this.station_list.len()) {
            this.current_processed_station = 0;
            this.station_list = [];
            this.last_station_check_complete_tick = GSController.GetTick();

            ProcessStationPunishments();
            return;
        }
    }

}