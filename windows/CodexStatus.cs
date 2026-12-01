using System;
using System.IO;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Threading;
using System.Windows.Forms;

// A Windows GUI entry point: the WPF window runs in this process, without a console.
internal static class CodexStatus
{
    [STAThread]
    private static int Main(string[] args)
    {
        try
        {
            bool smokeTest = Array.IndexOf(args, "--smoke-test") >= 0;
            bool demo = Array.IndexOf(args, "--demo") >= 0;
            bool startMinimized = Array.IndexOf(args, "--start-minimized") >= 0;
            using (Mutex mutex = new Mutex(false, "Local\\CodexStatus.SingleInstance.v1"))
            using (EventWaitHandle signal = new EventWaitHandle(false, EventResetMode.AutoReset, "Local\\CodexStatus.Show.v1"))
            {
                bool owns = false;
                if (!smokeTest && !demo)
                {
                    try { owns = mutex.WaitOne(0); } catch (AbandonedMutexException) { owns = true; }
                    if (!owns) { if (!startMinimized) signal.Set(); return 0; }
                }
                try { return Run(smokeTest, startMinimized, signal, demo); }
                finally { if (owns) mutex.ReleaseMutex(); }
            }
        }
        catch (Exception error)
        {
            MessageBox.Show(error.Message, "Codex Status", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }

    private static int Run(bool smokeTest, bool startMinimized, EventWaitHandle signal, bool demo)
    {
            string script = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Codex-Status.ps1");
            InitialSessionState state = InitialSessionState.CreateDefault();
            state.ExecutionPolicy = Microsoft.PowerShell.ExecutionPolicy.Bypass;
            using (Runspace runspace = RunspaceFactory.CreateRunspace(state))
            {
                runspace.ApartmentState = ApartmentState.STA;
                runspace.ThreadOptions = PSThreadOptions.UseCurrentThread;
                runspace.Open();
                using (PowerShell shell = PowerShell.Create())
                {
                    shell.Runspace = runspace;
                    shell.AddCommand(script);
                    if (smokeTest) shell.AddParameter("SmokeTest");
                    if (startMinimized) shell.AddParameter("StartMinimized");
                    if (demo) shell.AddParameter("Demo");
                    if (!smokeTest && !demo) shell.AddParameter("ShowSignal", signal);
                    shell.Invoke();
                    if (shell.HadErrors) throw new Exception(shell.Streams.Error[0].ToString());
                }
            }
            return 0;
    }
}
