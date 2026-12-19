package map;

import model.POI;
import javax.imageio.ImageIO;
import javax.swing.*;
import java.awt.*;
import java.awt.event.*;
import java.awt.image.BufferedImage;
import java.io.File;
import java.util.*;
import java.util.List;
import java.util.function.BiConsumer;

public class MapPanel extends JPanel {

    private BufferedImage mapImage;
    private List<POI> allPOIs = new ArrayList<>();
    private List<POI> highlightedPOIs = new ArrayList<>();
    private Double userLon = null, userLat = null;
    private double lonMin, lonMax, latMin, latMax;
    private String zone = "waterfront";
    private BiConsumer<Double, Double> clickCallback;
    
    // For image scaling
    private int imageX = 0;
    private int imageY = 0;
    private int scaledWidth = 0;
    private int scaledHeight = 0;

    private static final Map<String, Color> COLOR = Map.of(
            "restaurant", new Color(0, 128, 255),
            "shop", new Color(46, 184, 120),
            "toilets", new Color(148, 103, 189),
            "toliets", new Color(148, 103, 189)  // Fix typo in CSV
    );

    public MapPanel(String path) {
        setPreferredSize(new Dimension(700, 680));
        setBackground(new Color(240, 240, 240));
        loadImage(path);
        addMouseListener(new MouseAdapter() {
            @Override 
            public void mouseClicked(MouseEvent e) { 
                handleClick(e.getX(), e.getY()); 
            }
        });
        addComponentListener(new ComponentAdapter() {
            @Override
            public void componentResized(ComponentEvent e) {
                calculateImagePosition();
                repaint();
            }
        });
    }

    public void setZone(String z) { 
        this.zone = z; 
        calculateImagePosition();
        repaint();
    }
    
    public void setMapBounds(double minLon, double maxLon, double minLat, double maxLat) {
        this.lonMin = minLon;
        this.lonMax = maxLon;
        this.latMin = minLat;
        this.latMax = maxLat;
        System.out.println("Map bounds set to: Lon[" + minLon + "-" + maxLon + "], Lat[" + minLat + "-" + maxLat + "]");
        repaint();
    }
    
    public void setPOIs(List<POI> pois) { 
        this.allPOIs = pois; 
        
        // Debug: Print POI coordinates
        System.out.println("\n=== Loading " + pois.size() + " POIs for zone: " + zone + " ===");
        
        if (pois.isEmpty()) {
            System.out.println("WARNING: No POIs loaded!");
            return;
        }
        
        double minLon = Double.MAX_VALUE;
        double maxLon = -Double.MAX_VALUE;
        double minLat = Double.MAX_VALUE;
        double maxLat = -Double.MAX_VALUE;
        
        for (POI p : pois) {
            System.out.println("  " + p.name + " | lon=" + p.lon + " | lat=" + p.lat + " | type=" + p.type);
            
            if (p.lon < minLon) minLon = p.lon;
            if (p.lon > maxLon) maxLon = p.lon;
            if (p.lat < minLat) minLat = p.lat;
            if (p.lat > maxLat) maxLat = p.lat;
        }
        
        System.out.println("\n=== POI Coordinate Range ===");
        System.out.println("  Longitude: " + minLon + " to " + maxLon);
        System.out.println("  Latitude: " + minLat + " to " + maxLat);
        
        repaint(); 
    }
    
    public void setClickCallback(BiConsumer<Double, Double> cb) { this.clickCallback = cb; }
    
    public void setHighlighted(List<POI> pois){ 
        this.highlightedPOIs = (pois==null)?new ArrayList<>():pois; 
        repaint(); 
    }
    
    public void setUserPoint(double lon, double lat){ 
        this.userLon = lon; 
        this.userLat = lat; 
        repaint(); 
    }
    
    public void clearUserPoint(){ 
        userLon = null;
        userLat = null;
        highlightedPOIs.clear();
        repaint(); 
    }

    private void calculateImagePosition() {
        if (mapImage == null) return;
        
        int panelWidth = getWidth();
        int panelHeight = getHeight();
        int imageWidth = mapImage.getWidth();
        int imageHeight = mapImage.getHeight();
        
        if (panelWidth <= 0 || panelHeight <= 0) return;
        
        // Calculate scale to fit image within panel while maintaining aspect ratio
        double scaleX = (double) panelWidth / imageWidth;
        double scaleY = (double) panelHeight / imageHeight;
        double scale = Math.min(scaleX, scaleY);
        
        scaledWidth = (int) (imageWidth * scale);
        scaledHeight = (int) (imageHeight * scale);
        
        // Center the image
        imageX = (panelWidth - scaledWidth) / 2;
        imageY = (panelHeight - scaledHeight) / 2;
        
        System.out.println("Image position: x=" + imageX + ", y=" + imageY + ", w=" + scaledWidth + ", h=" + scaledHeight);
    }

    @Override
    protected void paintComponent(Graphics g){
        super.paintComponent(g);
        Graphics2D g2 = (Graphics2D) g;
        g2.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
        g2.setRenderingHint(RenderingHints.KEY_INTERPOLATION, RenderingHints.VALUE_INTERPOLATION_BILINEAR);
        
        // Fill background
        g2.setColor(new Color(240, 240, 240));
        g2.fillRect(0, 0, getWidth(), getHeight());
        
        // Draw image centered with aspect ratio preserved
        if (mapImage != null && scaledWidth > 0 && scaledHeight > 0) {
            g2.drawImage(mapImage, imageX, imageY, scaledWidth, scaledHeight, null);
        }
        
        // Draw all POIs (non-highlighted)
        int drawnCount = 0;
        for(POI p : allPOIs) {
            if(highlightedPOIs.contains(p)) continue;
            Point screenPos = lonLatToScreen(p.lon, p.lat);
            if (screenPos != null && isWithinImageBounds(screenPos)) {
                drawnCount++;
                // Draw point
                Color pointColor = COLOR.getOrDefault(p.type.toLowerCase(), Color.GRAY);
                g2.setColor(pointColor);
                g2.fillOval(screenPos.x - 4, screenPos.y - 4, 8, 8);
                g2.setColor(Color.BLACK);
                g2.drawOval(screenPos.x - 4, screenPos.y - 4, 8, 8);
                
                // Draw label
                drawLabel(g2, p.name, screenPos.x + 6, screenPos.y - 3, false);
            }
        }
        
        // Draw highlighted POIs
        for(POI p : highlightedPOIs) {
            Point screenPos = lonLatToScreen(p.lon, p.lat);
            if (screenPos != null && isWithinImageBounds(screenPos)) {
                g2.setColor(Color.RED);
                g2.fillOval(screenPos.x - 6, screenPos.y - 6, 12, 12);
                g2.setColor(Color.WHITE);
                g2.drawOval(screenPos.x - 6, screenPos.y - 6, 12, 12);
                
                // Draw label
                drawLabel(g2, p.name, screenPos.x + 8, screenPos.y - 3, true);
            }
        }
        
        // Draw user point
        if(userLon != null && userLat != null) {
            Point screenPos = lonLatToScreen(userLon, userLat);
            if (screenPos != null && isWithinImageBounds(screenPos)) {
                g2.setColor(Color.BLACK);
                g2.fillOval(screenPos.x - 5, screenPos.y - 5, 10, 10);
                g2.setColor(Color.YELLOW);
                g2.fillOval(screenPos.x - 3, screenPos.y - 3, 6, 6);
            }
        }
        
        if (allPOIs.isEmpty()) {
            System.out.println("No POIs to draw");
        } else if (drawnCount == 0 && scaledWidth > 0) {
            System.out.println("WARNING: No POIs were drawn on screen. Check if bounds match POI coordinates.");
            System.out.println("  Current bounds: Lon[" + lonMin + "-" + lonMax + "], Lat[" + latMin + "-" + latMax + "]");
            if (!allPOIs.isEmpty()) {
                System.out.println("  Sample POI: lon=" + allPOIs.get(0).lon + ", lat=" + allPOIs.get(0).lat);
            }
        }
    }
    
    private void drawLabel(Graphics2D g2, String text, int x, int y, boolean highlighted) {
        g2.setFont(new Font("SansSerif", highlighted ? Font.BOLD : Font.PLAIN, 10));
        FontMetrics fm = g2.getFontMetrics();
        int labelWidth = fm.stringWidth(text);
        int labelHeight = fm.getHeight();
        
        // Draw semi-transparent background
        g2.setColor(new Color(255, 255, 255, 200));
        g2.fillRect(x, y - labelHeight, labelWidth + 4, labelHeight + 2);
        g2.setColor(highlighted ? Color.RED : Color.BLACK);
        g2.drawString(text, x + 2, y - 2);
    }
    
    private boolean isWithinImageBounds(Point p) {
        return p != null && p.x >= imageX && p.x <= imageX + scaledWidth && 
               p.y >= imageY && p.y <= imageY + scaledHeight;
    }

    private Point lonLatToScreen(double lon, double lat) {
        if (scaledWidth <= 0 || scaledHeight <= 0) return null;
        
        // Check if coordinates are within bounds
        if (lon < lonMin || lon > lonMax || lat < latMin || lat > latMax) {
            return null;
        }
        
        // Normalize coordinates to 0-1 range based on map bounds
        double x = (lon - lonMin) / (lonMax - lonMin);
        double y = (latMax - lat) / (latMax - latMin);
        
        // Clamp to valid range
        x = Math.max(0, Math.min(1, x));
        y = Math.max(0, Math.min(1, y));
        
        int screenX = imageX + (int) (x * scaledWidth);
        int screenY = imageY + (int) (y * scaledHeight);
        
        return new Point(screenX, screenY);
    }

    private void handleClick(int mouseX, int mouseY) {
        // Check if click is within image bounds
        if (mouseX < imageX || mouseX > imageX + scaledWidth || 
            mouseY < imageY || mouseY > imageY + scaledHeight) {
            return;
        }
        
        // Convert screen coordinates to map coordinates
        double x = (double) (mouseX - imageX) / scaledWidth;
        double y = (double) (mouseY - imageY) / scaledHeight;
        
        double lon = lonMin + x * (lonMax - lonMin);
        double lat = latMax - y * (latMax - latMin);
        
        userLon = lon;
        userLat = lat;
        repaint();
        
        if(clickCallback != null) {
            clickCallback.accept(lon, lat);
        }
    }

    private void loadImage(String path) {
        try { 
            File imageFile = new File(path);
            if (!imageFile.exists()) {
                System.err.println("Image file not found: " + imageFile.getAbsolutePath());
                return;
            }
            mapImage = ImageIO.read(imageFile);
            if (mapImage != null) {
                System.out.println("Image loaded: " + mapImage.getWidth() + "x" + mapImage.getHeight());
                calculateImagePosition();
            } else {
                System.err.println("Failed to load image (null): " + path);
            }
        } catch(Exception e) { 
            System.err.println("Error loading image: " + path);
            System.err.println(e.getMessage());
            mapImage = null; 
        }
    }
}