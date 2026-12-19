package data;

import model.POI;
import java.io.*;
import java.util.*;

public class CSVLoader {

    public static List<POI> load(String path) {
        List<POI> list = new ArrayList<>();
        System.out.println("========== 加载CSV: " + path + " ==========");

        File file = new File(path);
        if (!file.exists()) {
            System.err.println("❌ 文件不存在: " + file.getAbsolutePath());
            return list;
        }

        try (BufferedReader br = new BufferedReader(new FileReader(path))) {
            String line;
            boolean first = true;
            int lineNum = 0;

            while ((line = br.readLine()) != null) {
                lineNum++;
                if (first) { first = false; continue; }
                line = line.trim();
                if (line.isEmpty()) continue;

                String[] p = line.split(",");
                if (p.length < 6) {
                    System.out.println("  跳过第" + lineNum + "行（列数不足）: " + line);
                    continue;
                }

                try {
                    int id = Integer.parseInt(p[0].trim());
                    String name = p[1].trim();
                    double lon = Double.parseDouble(p[2].trim());
                    double lat = Double.parseDouble(p[3].trim());
                    String type = p[4].trim();
                    String zone = p[5].trim();

                    // 自动修正尺度
                    if (lon > 200) lon /= 1e7;
                    if (lat > 200) lat /= 1e7;

                    // 修正位数不足的情况
                    if (lat < 10) lat *= 10;

                    System.out.println("  ✓ " + name + " → (" + lon + ", " + lat + ")");
                    list.add(new POI(id, name, lon, lat, type, zone));

                } catch (NumberFormatException e) {
                    System.out.println("  跳过第" + lineNum + "行（数字格式错误）");
                }
            }
        } catch (IOException e) {
            System.err.println("❌ 读取失败: " + e.getMessage());
        }

        System.out.println("========== 共加载 " + list.size() + " 个POI ==========\n");
        return list;
    }
}

