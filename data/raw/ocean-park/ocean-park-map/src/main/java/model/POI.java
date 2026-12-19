package model;

public class POI {
    public int id;
    public String name;
    public double lon;
    public double lat;
    public String type;
    public String zone;

    public POI(int id, String name, double lon, double lat, String type, String zone) {
        this.id = id;
        this.name = name;
        this.lon = lon;
        this.lat = lat;
        this.type = type;
        this.zone = zone;
    }

    @Override
    public String toString() {
        return name + " (" + type + ")";
    }
}
