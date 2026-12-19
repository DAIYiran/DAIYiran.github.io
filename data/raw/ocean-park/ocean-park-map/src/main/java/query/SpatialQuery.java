package query;

import model.POI;
import java.util.*;
import java.util.stream.Collectors;

public class SpatialQuery {

    public static double distance(POI p, double lon, double lat) {
        double dx = p.lon - lon;
        double dy = p.lat - lat;
        return Math.sqrt(dx * dx + dy * dy);
    }

    public static POI nearest(List<POI> pois, double lon, double lat, String type) {
        return pois.stream()
                .filter(p -> type == null || type.isEmpty() || p.type.equalsIgnoreCase(type))
                .min(Comparator.comparingDouble(p -> distance(p, lon, lat)))
                .orElse(null);
    }

    public static List<POI> topN(List<POI> pois, double lon, double lat, String type, int n) {
        return pois.stream()
                .filter(p -> type == null || type.isEmpty() || p.type.equalsIgnoreCase(type))
                .sorted(Comparator.comparingDouble(p -> distance(p, lon, lat)))
                .limit(n)
                .collect(Collectors.toList());
    }

    public static List<POI> buffer(List<POI> pois, double lon, double lat, double r, String type) {
        return pois.stream()
                .filter(p -> type == null || type.isEmpty() || p.type.equalsIgnoreCase(type))
                .filter(p -> distance(p, lon, lat) <= r)
                .collect(Collectors.toList());
    }
}
