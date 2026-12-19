package ui;

import data.CSVLoader;
import map.MapPanel;
import model.POI;
import query.SpatialQuery;

import javax.swing.*;
import javax.swing.border.*;
import java.awt.*;
import java.awt.event.*;
import java.util.List;

public class MainFrame extends JFrame {
    private List<POI> pois;
    private MapPanel mapPanel;
    private JTextField mapEastingField, mapNorthingField;
    private JTextField rightEastingField, rightNorthingField;
    private JComboBox<String> facilityCombo;
    private JTextField waitingField, diameterField, analysisNameField;
    private JTextArea resultArea;
    private JTextField overallField, tasteField, valueField, serviceField, hygieneField, decorField;
    private JTextField facilitySearchField, restaurantSearchField;
    
    // New fields for dynamic analysis panel
    private JPanel analysisPanel;
    private JLabel analysisTitleLabel;
    private JLabel analysisNameLabel;
    private JPanel ratingsPanel;
    private JPanel leftPanel;
    private JSplitPane centerSplitPane;
    
    // Zone bounds
    private static final double WATERFRONT_LON_MIN = 114.1700;
    private static final double WATERFRONT_LON_MAX = 114.1835;
    private static final double WATERFRONT_LAT_MIN = 22.2430;
    private static final double WATERFRONT_LAT_MAX = 22.2495;
    
    private static final double SUMMIT_LON_MIN = 114.1685;
    private static final double SUMMIT_LON_MAX = 114.1745;
    private static final double SUMMIT_LAT_MIN = 22.2300;
    private static final double SUMMIT_LAT_MAX = 22.2370;

    public MainFrame(String csvPath, String imagePath) {
        setTitle("Ocean Park GIS");
        setDefaultCloseOperation(EXIT_ON_CLOSE);
        setLayout(new BorderLayout());

        pois = CSVLoader.load(csvPath);
        buildUI(imagePath);
        pack();
        setLocationRelativeTo(null);
        setVisible(true);
    }

    private void buildUI(String imagePath) {
        add(buildTopBar(), BorderLayout.NORTH);
        centerSplitPane = new JSplitPane(JSplitPane.HORIZONTAL_SPLIT,
                buildLeftPanel(imagePath), buildRightPanel());
        centerSplitPane.setDividerLocation(700);
        centerSplitPane.setResizeWeight(0.55);
        add(centerSplitPane, BorderLayout.CENTER);
    }

    private JPanel buildTopBar() {
        JPanel bar = new JPanel(new FlowLayout(FlowLayout.LEFT, 15, 8));
        bar.setBackground(new Color(30, 80, 140));

        JButton btnWaterfront = styledButton("Waterfront");
        JButton btnSummit = styledButton("Summit");
        btnWaterfront.setBackground(new Color(70, 130, 220));
        btnWaterfront.setForeground(Color.WHITE);
        btnWaterfront.addActionListener(e -> switchZone("data/FinalWaterfront.csv", "data/waterfront.png", "waterfront"));
        btnSummit.addActionListener(e -> switchZone("data/FinalSummit.csv", "data/summit.png", "summit"));
        bar.add(btnWaterfront);
        bar.add(btnSummit);
        bar.add(Box.createHorizontalStrut(20));

        JLabel title = new JLabel(" Ocean Park GIS System ");
        title.setFont(new Font("SansSerif", Font.BOLD, 16));
        title.setForeground(Color.WHITE);
        bar.add(title);

        bar.add(styledLabel("Search Facility:", Color.WHITE));
        facilitySearchField = new JTextField(15);
        bar.add(facilitySearchField);
        JButton selFacBtn = styledButton("Go");
        selFacBtn.addActionListener(e -> searchFacility());
        bar.add(selFacBtn);

        return bar;
    }

    private void switchZone(String csv, String img, String zone) {
        System.out.println("\n=== Switching to " + zone + " ===");
        pois = CSVLoader.load(csv);
        
        // Create new map panel with correct zone
        mapPanel = new MapPanel(img);
        mapPanel.setZone(zone);
        
        // Set the correct bounds for the zone
        if (zone.equals("summit")) {
            mapPanel.setMapBounds(SUMMIT_LON_MIN, SUMMIT_LON_MAX, SUMMIT_LAT_MIN, SUMMIT_LAT_MAX);
        } else {
            mapPanel.setMapBounds(WATERFRONT_LON_MIN, WATERFRONT_LON_MAX, WATERFRONT_LAT_MIN, WATERFRONT_LAT_MAX);
        }
        
        mapPanel.setPOIs(pois);
        mapPanel.setClickCallback((lon, lat) -> {
            String xs = String.format("%.6f", lon);
            String ys = String.format("%.6f", lat);
            mapEastingField.setText(xs);
            mapNorthingField.setText(ys);
            rightEastingField.setText(xs);
            rightNorthingField.setText(ys);
        });
        
        // Rebuild left panel with the new map panel
        leftPanel = new JPanel(new BorderLayout());
        leftPanel.add(mapPanel, BorderLayout.CENTER);
        leftPanel.add(buildMapFooter(), BorderLayout.SOUTH);
        
        // Update the split pane
        centerSplitPane.setLeftComponent(leftPanel);
        
        revalidate();
        repaint();
    }

    private JPanel buildLeftPanel(String imagePath) {
        leftPanel = new JPanel(new BorderLayout());
        mapPanel = new MapPanel(imagePath);
        mapPanel.setZone("waterfront");
        mapPanel.setMapBounds(WATERFRONT_LON_MIN, WATERFRONT_LON_MAX, WATERFRONT_LAT_MIN, WATERFRONT_LAT_MAX);
        mapPanel.setPOIs(pois);
        mapPanel.setClickCallback((lon, lat) -> {
            String xs = String.format("%.6f", lon);
            String ys = String.format("%.6f", lat);
            mapEastingField.setText(xs);
            mapNorthingField.setText(ys);
            rightEastingField.setText(xs);
            rightNorthingField.setText(ys);
        });
        leftPanel.add(mapPanel, BorderLayout.CENTER);
        leftPanel.add(buildMapFooter(), BorderLayout.SOUTH);
        return leftPanel;
    }

    private JPanel buildMapFooter() {
        JPanel f = new JPanel(new FlowLayout(FlowLayout.LEFT, 6, 6));
        f.setBackground(new Color(200, 205, 210));
        f.add(new JLabel("Easting:"));
        mapEastingField = new JTextField(9);
        f.add(mapEastingField);
        f.add(new JLabel("Northing:"));
        mapNorthingField = new JTextField(9);
        f.add(mapNorthingField);
        f.add(Box.createHorizontalStrut(6));
        f.add(styledLabel("Location:", Color.BLACK));
        String[] types = {"Restaurant", "Shop", "Toilets"};
        for (String t : types) {
            JButton b = styledButton(t);
            b.addActionListener(e -> filterByType(t));
            f.add(b);
        }
        
        JButton clr = styledButton("Clear");
        clr.setBackground(new Color(180, 60, 60));
        clr.setForeground(Color.WHITE);
        clr.addActionListener(e -> clearAll());
        f.add(clr);
        
        return f;
    }

    private JPanel buildRightPanel() {
        JPanel p = new JPanel(new BorderLayout());
        p.setBackground(new Color(245, 245, 245));

        JPanel top = new JPanel(new GridLayout(2, 1, 5, 5));
        top.setBorder(new EmptyBorder(10, 10, 10, 10));
        top.add(buildLocationBox());
        top.add(buildFacilityBox());
        p.add(top, BorderLayout.NORTH);

        JPanel mid = new JPanel(new BorderLayout());
        mid.setBorder(new TitledBorder("Results"));
        resultArea = new JTextArea(12, 28);
        resultArea.setFont(new Font("Monospaced", Font.PLAIN, 12));
        resultArea.setEditable(false);
        mid.add(new JScrollPane(resultArea), BorderLayout.CENTER);
        p.add(mid, BorderLayout.CENTER);

        p.add(buildAnalysisPanel(), BorderLayout.SOUTH);
        return p;
    }

    private JPanel buildLocationBox() {
        JPanel box = new JPanel(new GridLayout(3, 2, 5, 5));
        box.setBorder(new TitledBorder("Location"));
        box.add(new JLabel("Easting:"));
        rightEastingField = new JTextField();
        box.add(rightEastingField);
        box.add(new JLabel("Northing:"));
        rightNorthingField = new JTextField();
        box.add(rightNorthingField);
        JButton nearest = styledButton("Find Nearest Facility");
        nearest.addActionListener(e -> findNearest());
        box.add(nearest);
        return box;
    }

    private JPanel buildFacilityBox() {
        JPanel box = new JPanel();
        box.setLayout(new BoxLayout(box, BoxLayout.Y_AXIS));
        box.setBorder(new TitledBorder("Facility Query"));
        box.setBackground(new Color(245, 245, 245));
        
        JPanel typeRow = new JPanel(new FlowLayout(FlowLayout.LEFT, 5, 5));
        typeRow.setBackground(new Color(245, 245, 245));
        typeRow.add(new JLabel("Facility Type:"));
        facilityCombo = new JComboBox<>(new String[]{"All", "Restaurant", "Shop", "Toilets"});
        facilityCombo.addActionListener(e -> {
            updateAnalysisLabels(facilityCombo.getSelectedItem().toString());
            toggleRatingsPanel();
        });
        typeRow.add(facilityCombo);
        box.add(typeRow);
        
        JPanel waitRow = new JPanel(new FlowLayout(FlowLayout.LEFT, 5, 5));
        waitRow.setBackground(new Color(245, 245, 245));
        waitRow.add(new JLabel("Waiting Time (min):"));
        waitingField = new JTextField(5);
        waitingField.setText("10");
        waitRow.add(waitingField);
        box.add(waitRow);
        
        JPanel buttonRow = new JPanel(new FlowLayout(FlowLayout.LEFT, 5, 5));
        buttonRow.setBackground(new Color(245, 245, 245));
        JButton go = styledButton("Go");
        go.addActionListener(e -> queryFacility());
        buttonRow.add(go);
        box.add(buttonRow);
        
        return box;
    }

    private JPanel buildAnalysisPanel() {
        analysisPanel = new JPanel(new BorderLayout(10, 10));
        analysisPanel.setBorder(new TitledBorder(""));

        analysisTitleLabel = new JLabel("Facility Analysis", SwingConstants.CENTER);
        analysisTitleLabel.setFont(new Font("SansSerif", Font.BOLD, 14));
        analysisTitleLabel.setForeground(new Color(30, 80, 140));
        analysisPanel.add(analysisTitleLabel, BorderLayout.NORTH);

        JPanel fields = new JPanel();
        fields.setLayout(new BoxLayout(fields, BoxLayout.Y_AXIS));
        fields.setBorder(new EmptyBorder(10, 15, 10, 15));
        fields.setBackground(new Color(250, 250, 250));

        JPanel nameRow = new JPanel(new FlowLayout(FlowLayout.LEFT, 10, 5));
        nameRow.setBackground(new Color(250, 250, 250));
        analysisNameLabel = new JLabel("Facility Name:");
        analysisNameLabel.setPreferredSize(new Dimension(120, 25));
        analysisNameField = new JTextField(20);
        nameRow.add(analysisNameLabel);
        nameRow.add(analysisNameField);
        fields.add(nameRow);

        JPanel diameterRow = new JPanel(new FlowLayout(FlowLayout.LEFT, 10, 5));
        diameterRow.setBackground(new Color(250, 250, 250));
        diameterRow.add(new JLabel("Search Diameter (m):"));
        diameterField = new JTextField(10);
        diameterRow.add(diameterField);
        fields.add(diameterRow);

        fields.add(Box.createRigidArea(new Dimension(0, 10)));

        ratingsPanel = new JPanel(new GridLayout(6, 2, 10, 5));
        ratingsPanel.setBorder(BorderFactory.createTitledBorder("Ratings (Restaurant only)"));
        ratingsPanel.setBackground(new Color(250, 250, 250));

        ratingsPanel.add(new JLabel("Overall:"));
        overallField = new JTextField();
        overallField.setEditable(false);
        ratingsPanel.add(overallField);

        ratingsPanel.add(new JLabel("Taste:"));
        tasteField = new JTextField();
        tasteField.setEditable(false);
        ratingsPanel.add(tasteField);

        ratingsPanel.add(new JLabel("Value:"));
        valueField = new JTextField();
        valueField.setEditable(false);
        ratingsPanel.add(valueField);

        ratingsPanel.add(new JLabel("Service:"));
        serviceField = new JTextField();
        serviceField.setEditable(false);
        ratingsPanel.add(serviceField);

        ratingsPanel.add(new JLabel("Hygiene:"));
        hygieneField = new JTextField();
        hygieneField.setEditable(false);
        ratingsPanel.add(hygieneField);

        ratingsPanel.add(new JLabel("Decor:"));
        decorField = new JTextField();
        decorField.setEditable(false);
        ratingsPanel.add(decorField);
        
        ratingsPanel.setVisible(false);
        fields.add(ratingsPanel);

        JButton analyze = styledButton("Analyze");
        analyze.setBackground(new Color(30, 80, 140));
        analyze.setForeground(Color.WHITE);
        analyze.setFont(new Font("SansSerif", Font.BOLD, 12));
        analyze.addActionListener(e -> analyzeFacility());

        JPanel buttonPanel = new JPanel();
        buttonPanel.setBackground(new Color(250, 250, 250));
        buttonPanel.add(analyze);

        analysisPanel.add(fields, BorderLayout.CENTER);
        analysisPanel.add(buttonPanel, BorderLayout.SOUTH);

        return analysisPanel;
    }
    
    private void toggleRatingsPanel() {
        String selectedType = facilityCombo.getSelectedItem().toString();
        if (selectedType.equalsIgnoreCase("Restaurant")) {
            ratingsPanel.setVisible(true);
        } else {
            ratingsPanel.setVisible(false);
            overallField.setText("");
            tasteField.setText("");
            valueField.setText("");
            serviceField.setText("");
            hygieneField.setText("");
            decorField.setText("");
        }
        analysisPanel.revalidate();
        analysisPanel.repaint();
    }

    private void updateAnalysisLabels(String facilityType) {
        if (facilityType == null || facilityType.equalsIgnoreCase("All")) {
            analysisTitleLabel.setText("Facility Analysis");
            analysisNameLabel.setText("Facility Name:");
        } else if (facilityType.equalsIgnoreCase("Restaurant")) {
            analysisTitleLabel.setText("Restaurant Analysis");
            analysisNameLabel.setText("Restaurant Name:");
        } else if (facilityType.equalsIgnoreCase("Shop")) {
            analysisTitleLabel.setText("Shop Analysis");
            analysisNameLabel.setText("Shop Name:");
        } else if (facilityType.equalsIgnoreCase("Toilets")) {
            analysisTitleLabel.setText("Toilets Analysis");
            analysisNameLabel.setText("Toilets Name:");
        }
    }

    private void findNearest() {
        try {
            double lon = Double.parseDouble(rightEastingField.getText().trim());
            double lat = Double.parseDouble(rightNorthingField.getText().trim());
            String type = facilityCombo.getSelectedItem().toString();
            if ("All".equals(type)) type = null;
            POI nearest = SpatialQuery.nearest(pois, lon, lat, type);
            if (nearest != null) {
                mapPanel.setHighlighted(List.of(nearest));
                mapPanel.setUserPoint(lon, lat);
                double dist = SpatialQuery.distance(nearest, lon, lat) * 111000;
                resultArea.setText(String.format("Nearest: %s\nType: %s\nDistance: %.1f m", nearest.name, nearest.type, dist));
            } else {
                resultArea.setText("No facility found.");
            }
        } catch (Exception ex) {
            resultArea.setText("Invalid coordinates.");
        }
    }

    private void queryFacility() {
        try {
            double lon = Double.parseDouble(rightEastingField.getText().trim());
            double lat = Double.parseDouble(rightNorthingField.getText().trim());
            int wait = Integer.parseInt(waitingField.getText().trim());
            String type = facilityCombo.getSelectedItem().toString();
            if ("All".equals(type)) type = null;

            List<POI> withinWait = SpatialQuery.buffer(pois, lon, lat, wait / 111000.0, type);
            mapPanel.setHighlighted(withinWait);
            mapPanel.setUserPoint(lon, lat);

            StringBuilder sb = new StringBuilder("Facilities within " + wait + " min walk:\n");
            withinWait.forEach(p -> sb.append(String.format(" • %s [%s] (%.0f m)\n", p.name, p.type, SpatialQuery.distance(p, lon, lat) * 111000)));
            resultArea.setText(sb.toString());
        } catch (Exception ex) {
            resultArea.setText("Invalid input.");
        }
    }

    private void analyzeFacility() {
        String name = analysisNameField.getText().trim();
        if (name.isEmpty()) {
            resultArea.setText("Enter facility name.");
            return;
        }
        try {
            double dia = Double.parseDouble(diameterField.getText().trim());
            double radius = dia / 2 / 111000.0;

            String selectedType = facilityCombo.getSelectedItem().toString();
            String searchType = selectedType.equalsIgnoreCase("All") ? null : selectedType.toLowerCase();

            POI target = pois.stream()
                    .filter(p -> (searchType == null || p.type.equalsIgnoreCase(searchType)) && p.name.equalsIgnoreCase(name))
                    .findFirst()
                    .orElse(null);

            if (target == null) {
                resultArea.setText("Facility not found.");
                return;
            }

            List<POI> nearby = SpatialQuery.buffer(pois, target.lon, target.lat, radius, null);

            long shops = nearby.stream().filter(p -> p.type.equalsIgnoreCase("shop")).count();
            long restaurants = nearby.stream().filter(p -> p.type.equalsIgnoreCase("restaurant")).count();
            long toilets = nearby.stream().filter(p -> p.type.equalsIgnoreCase("toilets")).count();

            resultArea.setText(String.format("Analysis for %s (%s):\n", target.name, target.type));
            resultArea.append(String.format("Nearby shops: %d\n", shops));
            resultArea.append(String.format("Nearby restaurants: %d\n", restaurants));
            resultArea.append(String.format("Nearby toilets: %d\n", toilets));
            resultArea.append(String.format("Distance radius: %.1f m\n", dia / 2));

            if (target.type.equalsIgnoreCase("restaurant")) {
                overallField.setText("N/A");
                tasteField.setText("N/A");
                valueField.setText("N/A");
                serviceField.setText("N/A");
                hygieneField.setText("N/A");
                decorField.setText("N/A");
            } else {
                overallField.setText("");
                tasteField.setText("");
                valueField.setText("");
                serviceField.setText("");
                hygieneField.setText("");
                decorField.setText("");
            }

        } catch (Exception ex) {
            resultArea.setText("Invalid diameter.");
            ex.printStackTrace();
        }
    }

    private void filterByType(String type) {
        List<POI> filtered = pois.stream().filter(p -> p.type.equalsIgnoreCase(type)).toList();
        mapPanel.setHighlighted(filtered);
        resultArea.setText(type + " locations (" + filtered.size() + "):\n");
        filtered.forEach(p -> resultArea.append(" • " + p.name + "\n"));
    }

    private void searchFacility() {
        String kw = facilitySearchField.getText().trim().toLowerCase();
        var matches = pois.stream().filter(p -> p.name.toLowerCase().contains(kw)).toList();
        mapPanel.setHighlighted(matches);
        resultArea.setText("Facility search: \"" + kw + "\" → " + matches.size() + " found\n");
        matches.forEach(p -> resultArea.append(" • " + p.name + " [" + p.type + "]\n"));
    }

    private void searchRestaurant() {
        String kw = restaurantSearchField.getText().trim().toLowerCase();
        var matches = pois.stream().filter(p -> p.name.toLowerCase().contains(kw)).toList();
        mapPanel.setHighlighted(matches);
        resultArea.setText("Facility search: \"" + kw + "\" → " + matches.size() + " found\n");
        matches.forEach(p -> resultArea.append(" • " + p.name + " [" + p.type + "]\n"));
        if (!matches.isEmpty()) analysisNameField.setText(matches.get(0).name);
    }

    private void clearAll() {
        mapPanel.clearUserPoint();
        mapEastingField.setText("");
        mapNorthingField.setText("");
        rightEastingField.setText("");
        rightNorthingField.setText("");
        resultArea.setText("");
        analysisNameField.setText("");
        diameterField.setText("");
        facilityCombo.setSelectedIndex(0);
    }

    private JButton styledButton(String t) {
        JButton b = new JButton(t);
        b.setFont(new Font("SansSerif", Font.PLAIN, 12));
        b.setFocusPainted(false);
        return b;
    }

    private JLabel styledLabel(String t, Color c) {
        JLabel l = new JLabel(t);
        l.setFont(new Font("SansSerif", Font.PLAIN, 12));
        l.setForeground(c);
        return l;
    }
}