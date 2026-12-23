# Load constraints/m_qspi.sdc with stub SDC commands and check it (BUG-035).
# usage: tclsh sdc_check.tcl <m_qspi.sdc>
# Checks: the four primary periods come from QSPI_*_PERIOD when the integrator sets them, every
# pair of the four domains (at least 12 bounds) gets set_max_delay -datapath_only bounded by the destination period
# and a hold false path, the reset paths and the CS-rise margin are constrained (RDC F-04, F-05),
# and the SDC still loads with no variable set (defaults).
set ::errors 0
proc fail {msg} { incr ::errors; puts "  CHECK FAIL: $msg" }
proc reset_db {} { array unset ::clk; array set ::clk {}; set ::maxd {}; set ::fph {}; set ::fp {}; set ::mind {} }
proc get_ports {args} { return [lindex $args end] }
proc get_pins  {args} { return [lindex $args end] }
proc get_clocks {names} { return $names }
proc create_clock {args} {
  set name [lindex $args [expr {[lsearch $args -name] + 1}]]
  set ::clk($name) [lindex $args [expr {[lsearch $args -period] + 1}]]
}
proc create_generated_clock {args} {
  set ::clk([lindex $args [expr {[lsearch $args -name] + 1}]]) generated
}
proc set_clock_groups {args} {}
proc set_max_delay {args} { lappend ::maxd $args }
proc set_false_path {args} { if {[lsearch $args -hold] >= 0} { lappend ::fph $args } else { lappend ::fp $args } }
proc set_min_delay {args} { lappend ::mind $args }
proc set_load {args} {}
set ::scan_off 0
proc set_case_analysis {v port} { if {$v == 0 && $port eq "i_scan_mode"} { set ::scan_off 1 } }
set sdc [lindex $argv 0]

# 1. Integrator values
reset_db
set QSPI_APB_PERIOD 8.0; set QSPI_AXI_PERIOD 4.0; set QSPI_SERIAL_PERIOD 2.5; set QSPI_TGT_PERIOD 30.0
source $sdc
foreach {c v} {CLK_APB 8.0 CLK_AXI 4.0 CLK_SERIAL 2.5 CLK_TGT 30.0} {
  if {![info exists ::clk($c)]} { fail "$c not created" } elseif {$::clk($c) != $v} {
    fail "$c period $::clk($c), expected the integrator value $v" }
}
if {!$::scan_off} { fail "i_scan_mode is not set to 0 for functional timing" }
if {[llength $::maxd] < 12} { fail "[llength $::maxd] inter-domain max_delay commands, expected 12 or more" }
if {[llength $::fph] < 12} { fail "[llength $::fph] hold false paths, expected 12 or more" }
foreach m $::maxd {
  if {[lsearch $m -datapath_only] < 0} { fail "max_delay without -datapath_only: $m" }
  set to [lindex $m [expr {[lsearch $m -to] + 1}]]
  set v [lindex $m end]
  if {[lsearch $to CLK_SERIAL] >= 0 && $v != 2.5} { fail "bound to SERIAL is $v, expected 2.5" }
  if {[lsearch $to CLK_APB] >= 0 && $v != 8.0} { fail "bound to APB is $v, expected 8.0" }
}
# RDC review 2026-12-23 F-04: CS rising keeps half an SCLK period to the last target clock edge.
set ok 0
foreach m $::mind {
  if {[lindex $m [expr {[lsearch $m -from] + 1}]] eq "CLK_TGT_CS" && [lsearch $m -15.0] >= 0} { set ok 1 }
}
if {!$ok} { fail "no set_min_delay of minus half an SCLK period from CLK_TGT_CS" }
foreach m $::fph {
  if {[lindex $m [expr {[lsearch $m -from] + 1}]] eq "CLK_TGT_CS"} { fail "hold from CLK_TGT_CS is not checked: $m" }
}
# F-05: the raw reset pins and the target reset release are false paths, and nothing else of the
# reset network is.
set pins 0; set rel 0
foreach m $::fp {
  set from [lindex $m [expr {[lsearch $m -from] + 1}]]
  if {$from eq "i_rst_n_apb i_rst_n_axi i_rst_n_serial"} { set pins 1 }
  if {[lsearch $m "u_rst_sync/u_dont_touch_scan_rst_target/Z"] >= 0} {
    set to [lindex $m [expr {[lsearch $m -to] + 1}]]
    if {[lsearch $to CLK_TGT_SAMPLE_R] >= 0 && [lsearch $to CLK_APB] < 0} { set rel 1 }
  }
}
if {!$pins} { fail "no false path from the raw reset pins" }
if {!$rel}  { fail "no false path from the target reset to the target clocks only" }
# 2. Defaults
foreach v {QSPI_APB_PERIOD QSPI_AXI_PERIOD QSPI_SERIAL_PERIOD QSPI_TGT_PERIOD} { unset $v }
reset_db
if {[catch {source $sdc} e]} { fail "SDC does not load with defaults: $e" }
if {[llength [array names ::clk]] < 4} { fail "defaults create [llength [array names ::clk]] clocks" }

if {$::errors == 0} { puts "TEST TC_SDC_PERIODS PASS" } else { puts "TEST TC_SDC_PERIODS FAIL ($::errors errors)" }
