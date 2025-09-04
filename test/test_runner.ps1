$tests= Get-ChildItem -Filter "*_test.sv" -Path .\test -Name
$workDir= "C:\Users\Patrick\Desktop\Dev Projects\Verilog\RV32IMFZ"

$tests | ForEach-Object {
    C:\iverilog\bin\iverilog.exe -g2012 -y $workDir -o "$workDir\testbuild\$_.vp" "$workDir\test\$_" | vvp "$workDir\testbuild\$_.vp" | Out-Default
}