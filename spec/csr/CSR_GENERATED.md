# Generated CSR block

Do not edit these files by hand (rule R-073). Change the workbook and run `vlsit_csr_generate.py generate` again (R-074).

| Item | Value |
|---|---|
| Generator | APB-CSR-Generator/CSR_Generation.py (repository submodule APB-CSR-Generator) |
| Generator commit | 2d651c0 (v3.3); regenerating the previous workbook with it reproduces the previous files except the date |
| Workbook | spec/qspi_CSR_Specification_RTL.xlsx |
| Workbook SHA-256 | 97e41969258c1eca73a7f92cdd1b14e113ff0212dee7f9d334a9669ca41489ce |
| Sheet | CSR |
| Module | m_vlsit_csr_qspi |
| Synchronizer module | m_vlsit_csr_sync (the generator calls it m_csr_sync; renamed for the m_vlsit_ prefix) |
| Generator version | 3.3 |
| PARA_ASYNCHRONOUS default | 0 (register clock = i_clk_apb) |
| Registers | 15 |
| Generated | 2026-12-23T13:20:49; regenerated 2026-12-23 after the description update of BUG-047 and again after BUG-050: both `.sv` files identical |
| Ports | 77 (checked against the workbook) |

| File | SHA-256 |
|---|---|
| m_vlsit_csr_qspi.sv | c9812bd468b819db3f7e0f540c08c39e4918c216de7cab92f01d9821bb37dc64 (LF line ends) |
| m_vlsit_csr_sync.sv | cf164306f9d1c1e36580b0bd27f547108ba296bf532f137d18a610c5577c1099 (LF line ends) |
