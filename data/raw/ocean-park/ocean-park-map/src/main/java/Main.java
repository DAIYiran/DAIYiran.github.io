import ui.MainFrame;
import javax.swing.SwingUtilities;

public class Main {
    public static void main(String[] args) {
        // 初始加载：先载山下的 Waterfront
        String csvPath = "data/FinalWaterfront.csv";
        String imagePath = "data/waterfront.png";

        SwingUtilities.invokeLater(() -> new MainFrame(csvPath, imagePath));
    }
}
