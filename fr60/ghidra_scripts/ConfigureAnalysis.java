//@category FR60

import ghidra.app.script.GhidraScript;

public class ConfigureAnalysis extends GhidraScript {
    @Override
    public void run() throws Exception {
        setAnalysisOption(currentProgram, "Decompiler Parameter ID", "true");
        setAnalysisOption(currentProgram, "Decompiler Parameter ID.Commit Data Types", "true");
        setAnalysisOption(currentProgram, "Decompiler Parameter ID.Analysis Clear Level", "DEFAULT");
        String[] args = getScriptArgs();
        boolean enableDwarf = args.length > 0 && "elf".equals(args[0]);
        setAnalysisOption(currentProgram, "DWARF", Boolean.toString(enableDwarf));
        setAnalysisOption(currentProgram, "DWARF.Import Source Line Info", "false");
        setAnalysisOption(currentProgram, "Variadic Function Signature Override", Boolean.toString(enableDwarf));
        setAnalysisOption(currentProgram, "DWARF.Ignore Parameter Storage Info", Boolean.toString(enableDwarf));
        setAnalysisOption(currentProgram, "DWARF.Default Calling Convention",
            enableDwarf ? "default" : "");
    }
}
