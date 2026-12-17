using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Windows.Forms;

[assembly: AssemblyTitle("Starfall")]
[assembly: AssemblyProduct("Starfall")]
[assembly: AssemblyDescription("Launch the local Starfall game")]

internal static class Starfall
{
    private const string EngineName = "Godot_v4.7.2-stable_win64.exe";

    [STAThread]
    private static int Main()
    {
        try
        {
            string folder = AppDomain.CurrentDomain.BaseDirectory.TrimEnd(Path.DirectorySeparatorChar);
            string desktop = Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory);
            string engine = Path.Combine(desktop, EngineName);
            if (!File.Exists(engine))
                throw new FileNotFoundException("Starfall needs Godot 4.7.2. Place " + EngineName + " on your desktop.");
            if (!File.Exists(Path.Combine(folder, "project.godot")) ||
                !File.Exists(Path.Combine(folder, "room_3d", "room.tscn")))
                throw new FileNotFoundException("Please keep Starfall.exe beside the Starfall project.godot file.");

            var start = new ProcessStartInfo(engine, "--path \"" + folder + "\"") {
                WorkingDirectory = folder,
                UseShellExecute = false,
                CreateNoWindow = true
            };
            using (var game = Process.Start(start))
            {
                if (game == null)
                    throw new InvalidOperationException("Windows could not start the game.");
            }
            return 0;
        }
        catch (Exception error)
        {
            MessageBox.Show(error.Message, "Starfall", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }
}
