using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Threading;

internal static class Program
{
    [STAThread]
    private static int Main(string[] args)
    {
        bool ownsLaunch;
        using (var launchMutex = new Mutex(true, @"Local\CodexPaimonStarlightLauncher", out ownsLaunch))
        {
            if (!ownsLaunch)
            {
                return 0;
            }

            return Run(args);
        }
    }

    private static int Run(string[] args)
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

            process.WaitForExit();
            int exitCode = process.ExitCode;
            process.Dispose();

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
}
