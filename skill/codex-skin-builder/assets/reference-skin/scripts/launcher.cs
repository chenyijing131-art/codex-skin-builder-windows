using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Threading;

internal static class Program
{
    private const int SwRestore = 9;

    [DllImport("user32.dll")]
    private static extern bool SetForegroundWindow(IntPtr windowHandle);

    [DllImport("user32.dll")]
    private static extern bool ShowWindowAsync(IntPtr windowHandle, int command);

    [STAThread]
    private static int Main(string[] args)
    {
        try
        {
            string scriptDirectory = AppDomain.CurrentDomain.BaseDirectory;
            string startScript = Path.Combine(scriptDirectory, "start-paimon-starlight-skin.ps1");
            if (!File.Exists(startScript))
            {
                throw new FileNotFoundException("The Paimon Starlight start script was not found.", startScript);
            }

            string powerShell = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.System),
                @"WindowsPowerShell\v1.0\powershell.exe");
            string forwardedArguments = args.Length == 0
                ? "-Port 9348 -RestartExisting"
                : string.Join(" ", args.Select(QuoteArgument));
            string powerShellArguments =
                "-NoProfile -ExecutionPolicy RemoteSigned -File " +
                QuoteArgument(startScript) + " " + forwardedArguments;

            var startInfo = new ProcessStartInfo
            {
                FileName = powerShell,
                Arguments = powerShellArguments,
                WorkingDirectory = Path.GetDirectoryName(scriptDirectory.TrimEnd(Path.DirectorySeparatorChar)),
                UseShellExecute = false,
                CreateNoWindow = true,
                WindowStyle = ProcessWindowStyle.Hidden
            };
            Process process = Process.Start(startInfo);
            if (process == null)
            {
                throw new InvalidOperationException("The Paimon Starlight start process could not be created.");
            }

            process.WaitForExit(60000);
            int exitCode = process.HasExited ? process.ExitCode : 0;
            process.Dispose();

            if (!ActivateCodexWindow(15000))
            {
                throw new InvalidOperationException("Codex was prepared, but its window could not be brought to the foreground.");
            }

            if (exitCode != 0)
            {
                throw new InvalidOperationException("The Paimon Starlight start process exited with code " + exitCode + ".");
            }
            return 0;
        }
        catch (Exception exception)
        {
            try
            {
                string stateDirectory = Path.Combine(
                    Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                    "CodexSkin",
                    "codex-paimon-starlight-skin");
                Directory.CreateDirectory(stateDirectory);
                File.AppendAllText(
                    Path.Combine(stateDirectory, "launcher-error.log"),
                    DateTime.UtcNow.ToString("o") + " " + exception + Environment.NewLine);
            }
            catch
            {
            }
            return 1;
        }
    }

    private static string QuoteArgument(string value)
    {
        if (value.Length > 0 && value.All(character => !char.IsWhiteSpace(character) && character != '"'))
        {
            return value;
        }

        return "\"" + value.Replace("\"", "\\\"") + "\"";
    }

    private static bool ActivateCodexWindow(int timeoutMilliseconds)
    {
        Stopwatch stopwatch = Stopwatch.StartNew();
        do
        {
            foreach (Process process in Process.GetProcessesByName("ChatGPT"))
            {
                try
                {
                    process.Refresh();
                    IntPtr windowHandle = process.MainWindowHandle;
                    if (windowHandle == IntPtr.Zero)
                    {
                        continue;
                    }

                    ShowWindowAsync(windowHandle, SwRestore);
                    if (SetForegroundWindow(windowHandle))
                    {
                        return true;
                    }
                }
                finally
                {
                    process.Dispose();
                }
            }

            Thread.Sleep(250);
        }
        while (stopwatch.ElapsedMilliseconds < timeoutMilliseconds);

        return false;
    }
}
