class StationChecker {
    station_id = -1;
    has_violation = false;

    constructor(station_id)
    {
        this.station_id = station_id;
        this.has_violation = false;
    }

    function min(a, b) 
    { 
        return a < b ? a : b; 
    }

    function max(a, b) 
    { 
        return a > b ? a : b; 
    }

    function GetDensity(centroid)
    {
        return (centroid.total * 100) / max((abs(centroid.max_x - centroid.min_x) + 1) * (abs(centroid.max_y - centroid.min_y) + 1), 1);
    }

    function CompareCentroidToBBox(centroid, box)
    {
        if(centroid.total == 0 || box.total == 0) {
            return;
        }

        local min_extent = 0;
        if(box.max_x - box.min_x < box.max_y - box.min_y) {
            min_extent = (box.max_x - box.min_x) + 1;
        } else {
            min_extent = (box.max_y - box.min_y) + 1;
        }

        local density = GetDensity(centroid);

        //GSLog.Info("Min extent of bbox: " + min_extent);

        local allowed_extent = max((sqrt(min_extent)).tointeger(), 3);
        //GSLog.Info("Allowed extent: " + allowed_extent);

        local dist_x = min(abs(centroid.x - box.min_x), abs(centroid.x - box.max_x));
        local dist_y = min(abs(centroid.y - box.min_y), abs(centroid.y - box.max_y));

        // allow for coordinates within the bounding box
        if(centroid.x >= box.min_x && centroid.x <= box.max_x) {
            dist_x = 0;
        }

        // allow for coordinates within the bounding box
        if(centroid.y >= box.min_y && centroid.y <= box.max_y) {
            dist_y = 0;
        }

        //GSLog.Info("Centroid distance: " + dist_x + "/" + dist_y);

        local allowed_distance = GSController.GetSetting("allowed_distance_between_station_components")
        if(dist_x > allowed_distance || dist_y > allowed_distance) {
            has_violation = true;
            // GSLog.Info("Station " + GSStation.GetName(this.station_id) + " is in violation of distance between components " + allowed_distance + " with " + dist_x + "/" + dist_y + ".");
        }
    }

    function GetCentroid(station_type, include_rail_buildings)
    {
        local tile_list = GSTileList_StationType(this.station_id, station_type);

        local sum_x = 0;
        local sum_y = 0;
        local total_tiles = 0;

        local min_x = 2147483647;
        local min_y = 2147483647;

        local max_x = -1;
        local max_y = -1;


        foreach(tile, _ in tile_list) {
            
            if(include_rail_buildings || station_type != GSStation.STATION_TRAIN || GSRail.IsRailTile(tile)) {
                if (tile != GSMap.TILE_INVALID) {
                    local x =  GSMap.GetTileX(tile);
                    local y =  GSMap.GetTileY(tile)
                    sum_x += x;
                    sum_y += y;

                    if(x < min_x) { min_x = x; }
                    if(y < min_y) { min_y = y; }
                    if(x > max_x) { max_x = x; }
                    if(y > max_y) { max_y = y; }

                    total_tiles++;
                }
            } else {
                // is a station building, do nothing
            }
        }

        if(total_tiles > 0) {
            return {
                ["x"] = sum_x / total_tiles, ["y"] = sum_y / total_tiles, 
                ["sum_x"] = sum_x, ["sum_y"] = sum_y,
                ["min_x"] = min_x, ["max_x"] = max_x, 
                ["min_y"] = min_y, ["max_y"] = max_y,
                ["total"] = total_tiles};
            }

        return {["x"] = -1, ["y"] = -1, ["total"] = 0};
    }

    function CheckStation()
    {
        // GSLog.Info("Checking station " + GSStation.GetName(this.station_id));

        local station_types = [
            GSStation.STATION_TRAIN, 
            GSStation.STATION_TRUCK_STOP, 
            GSStation.STATION_BUS_STOP, 
            GSStation.STATION_AIRPORT, 
            GSStation.STATION_DOCK
            ];

        local centroids = {
            ["overall"] = {["total"] = 0},
            [GSStation.STATION_TRAIN] = {["total"] = 0},
            [GSStation.STATION_TRUCK_STOP] = { ["total"] = 0},
            [GSStation.STATION_BUS_STOP] = {["total"] = 0},
            [GSStation.STATION_AIRPORT] = {["total"] = 0},
            [GSStation.STATION_DOCK] = {["total"] = 0},
            ["train_functional"] = {["total"] = 0},
        };

        local is_small_train_only_dock = true;

        foreach (station_type in station_types) {
            centroids[station_type] = GetCentroid(station_type, false);

            if(centroids[station_type].total != 0 && station_type != GSStation.STATION_TRAIN && station_type != GSStation.STATION_DOCK) {
                is_small_train_only_dock = false;
            }
        }

        centroids["train_functional"] = GetCentroid(GSStation.STATION_TRAIN, true);
        centroids["overall"] = GetCentroid(GSStation.STATION_ANY, true);

        if(centroids["overall"].total < 8 &&
            abs(centroids["overall"].max_x - centroids["overall"].min_x) < 4 &&
            abs(centroids["overall"].max_y - centroids["overall"].min_y) < 4) {
            // ignore small stations with small bounding boxes
            return false;
        }

        if(is_small_train_only_dock && (
            centroids["train_functional"].total == 0 || 
            centroids[GSStation.STATION_DOCK].total == 0 ||
            centroids["train_functional"].total > 8)) {
            // Don't count station with no functional train component or no docks
            is_small_train_only_dock = false;
        }

        local overall_density = GetDensity(centroids.overall);
        local min_allowed_density = 
            centroids[GSStation.STATION_AIRPORT].total == 0 ? GSController.GetSetting("min_station_density") :  GSController.GetSetting("min_station_density_airport");

        // train-only docks are allowed lower density
        if(is_small_train_only_dock) {
            min_allowed_density = min_allowed_density / 2;
        }

        if(overall_density < min_allowed_density) {
            has_violation = true;
            // GSLog.Info("Station " + GSStation.GetName(this.station_id) + " is in violation of allowed density " + min_allowed_density + " with " + overall_density + " density.");
            return has_violation;
        }

        if(centroids[GSStation.STATION_TRAIN].x != -1) {
            CompareCentroidToBBox(centroids[GSStation.STATION_BUS_STOP], centroids["train_functional"]);
            CompareCentroidToBBox(centroids[GSStation.STATION_TRUCK_STOP], centroids["train_functional"]);
            CompareCentroidToBBox(centroids[GSStation.STATION_DOCK], centroids["train_functional"]);
            if(centroids[GSStation.STATION_AIRPORT].total > 0 && centroids[GSStation.STATION_AIRPORT].total <= 4) {
                CompareCentroidToBBox(centroids[GSStation.STATION_AIRPORT], centroids["train_functional"]);
            }
        }

        if(centroids[GSStation.STATION_AIRPORT].x != -1) {
            CompareCentroidToBBox(centroids[GSStation.STATION_BUS_STOP], centroids[GSStation.STATION_AIRPORT]);
            CompareCentroidToBBox(centroids[GSStation.STATION_TRUCK_STOP], centroids[GSStation.STATION_AIRPORT]);
            CompareCentroidToBBox(centroids[GSStation.STATION_DOCK], centroids[GSStation.STATION_AIRPORT]);
            CompareCentroidToBBox(centroids[GSStation.STATION_DOCK], centroids[GSStation.STATION_TRAIN]);
            if(centroids["train_functional"].total > 0 && centroids["train_functional"].total <= 5) {
                CompareCentroidToBBox(centroids["train_functional"], centroids[GSStation.STATION_AIRPORT]);
            }
        }

        return has_violation;
    }
}