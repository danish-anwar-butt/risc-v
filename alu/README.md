# Generic SystemVerilog sim/regression setup (Questa + make)

    Makefile
    rtl/        design sources            (alu_pkg.sv, alu.sv)
    tb/         testbench                 (alu_tb.sv: top level, reads +SEED= +N=, prints TEST PASSED / FAILED)
    mutants/    deliberately faulty DUTs  (bad_alu.sv - same module name as the real one)
    filelists/  one .f per configuration  (rtl.f, bad.f) - paths relative to the project root
    scripts/    wave.do
    build/      generated: per file list a work library, logs and wlf files

    make              # help
    make run          # FL=rtl SEED=1
    make regress      # 5 seeds on rtl + the faulty design must be caught
    make gui          # waves

## Reuse for another design
1. Sources in rtl/, testbench in tb/, write filelists/rtl.f (compile order matters: packages first).
2. make TOP=<your_tb_module> ...   (or change TOP at the top of the Makefile).
3. The testbench must print PASS_STR ("TEST PASSED") only on success, and should read +SEED= / +N=.
4. More configurations: add filelists/<name>.f and run  make run FL=<name>.
