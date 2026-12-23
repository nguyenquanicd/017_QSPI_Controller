# QSPI Controller

## IP overview and status

Quad Serial Peripheral Interface (QSPI) controller/target IP with design specification, register map, RTL, and historical source packages.

**Status:** Inventory: 21 RTL source file(s), 5 specification/reference artifact(s), and 16 verification file(s) are present. Functional, lint, CDC/RDC, formal, and synthesis status was not rerun or re-certified by this directory reorganization.

## Standard directory structure

~~~text
<IP>/
├── README.md             Overall IP description and current status
├── LICENSE               Usage terms and retained upstream notices
├── spec/
│   ├── README.md          Index of key specifications, registers, and figures
│   └── spec/figures/           Block diagrams, waveforms, and specification figures
├── rtl/                   Active synthesizable RTL; the sole filelist is filelist.f
├── lint/                  Lint setup and retained lint evidence
├── cdc/                   Clock-domain-crossing analysis and reports
├── rdc/                   Reset-domain-crossing analysis and reports
├── sdc/                   Timing constraints and timing collateral
├── syn/                   Synthesis setup and evidence
├── research/              Source research and external references
├── verification/          Exactly five direct categories
│   ├── docs/              Flat folder for plans, reports, and documentation
│   ├── tests/             Reusable testcase sources and generators
│   ├── models/            Independent reference models
│   ├── env/               Testbench, BFMs, scripts, and configuration
│   └── sim/               Isolated runs and preserved run archives
├── review/
│   ├── reference/         Supporting review evidence
│   └── *.md               One Markdown report per review step
└── archive/               Historical source snapshots and inactive collateral
~~~

000_Common is a shared-library exception and does not use this per-IP layout. Existing self-contained simulation workspaces remain atomic under verification/sim/ where moving their internal files would invalidate recorded run inputs or relative-path assumptions. formal/ is used when a standalone formal environment can be separated safely; otherwise formal collateral remains inside that self-contained verification package.

## Tổng quan IP và trạng thái

Quad Serial Peripheral Interface (QSPI) controller/target IP with design specification, register map, RTL, and historical source packages.

**Trạng thái:** Inventory: 21 RTL source file(s), 5 specification/reference artifact(s), and 16 verification file(s) are present. Functional, lint, CDC/RDC, formal, and synthesis status was not rerun or re-certified by this directory reorganization.

## Cấu trúc thư mục chuẩn

~~~text
<IP>/
├── README.md             Mô tả IP và trạng thái có bằng chứng
├── LICENSE               Điều khoản sử dụng và thông báo nguồn
├── spec/
│   ├── README.md          Chỉ mục đặc tả, thanh ghi và hình vẽ chính
│   └── spec/figures/           Sơ đồ khối, waveform và hình của đặc tả
├── rtl/                   RTL tổng hợp được; filelist duy nhất là filelist.f
├── lint/                  Cấu hình lint và bằng chứng lint
├── cdc/                   Phân tích và báo cáo crossing clock domain
├── rdc/                   Phân tích và báo cáo crossing reset domain
├── sdc/                   Ràng buộc và tài liệu timing
├── syn/                   Cấu hình và bằng chứng synthesis
├── research/              Nghiên cứu nguồn và tài liệu tham khảo
├── verification/          Đúng năm loại thư mục trực tiếp
│   ├── docs/              Thư mục phẳng chứa plan, report và tài liệu
│   ├── tests/             Testcase và script sinh testcase
│   ├── models/            Reference model độc lập
│   ├── env/               Testbench, BFM, script và cấu hình
│   └── sim/               Run mô phỏng và archive được giữ lại
├── review/
│   ├── reference/         Bằng chứng hỗ trợ review
│   └── *.md               Mỗi bước review có một report Markdown
└── archive/               Snapshot RTL cũ và tài liệu không còn hoạt động
~~~


## English

This package contains the current QSPI controller/target Hardware Design Specification (HDS), its CSR workbook, the generated RTL, diagrams, waveforms, and implementation notes. `VLSIT_QSPI_CONTROLLER_HDS.md` is the normative design contract. Previous drafts and source-IP analyses are retained under `archive/` and `research/` and do not override the current HDS.

### Package contents

| Path | Purpose |
|---|---|
| `VLSIT_QSPI_CONTROLLER_HDS.md` | Current VLSIT HDS; the CSR workbook is the sole source for software-visible register definitions. |
| `qspi_CSR_Specification_RTL.xlsx` | Current CSR workbook, including the reserved `qspi_ctrl` lane-format field range. |
| `rtl/` | Retained baseline source set with the earlier generated CSR RTL. |
| `syn/` | `run_syn.sh` maps the IP with Yosys and checks 600 MHz and at most 15 cells per path (pre-layout estimate) for the default, XIP and largest configuration; `sta.py` is its timing check; `SYN_REPORT_2026-12-23.md` holds the latest timing, area, leakage and lint results. |
| `rtl/` | Refreshed QSPI source set with CSR generated by APB-CSR-Generator v3.3; event CDC uses shared `000_Common/rtl_lib/m_vlsit_event_sync.sv`; compile with `rtl/filelist.f`. |
| `spec/figures/block_diagram/` | Editable draw.io diagrams, JSON diagram specifications, and SVG renderings. |
| `spec/figures/waveforms/` | WaveJSON sources, SVG waveforms, and available offline HTML viewers for WF-001 through WF-018. |
| `lint/` | Final Verilator lint log. |
| `RTL_Generation_Plan_For_Approval.md` | Approved architecture and implementation plan. |
| `RTL_Generation_Report.md` | RTL implementation, lint, rule-check, and open signoff status. |
| `research/open_core_ip/` | Earlier OpenCore IP analysis and register inventory; background material only. |
| `archive/` | Superseded specification drafts, their associated diagrams, waveforms, research notes, and a historical CSR workbook. |
| `reference/README.md` | Location and redistribution notes for protocol references. |

### Current implementation baseline

- Standard SPI controller and target modes share the external data pads and operate mutually exclusively. Dual, Quad, and QPI 4-4-4 formats are controller-only.
- The SoC configures the IP through APB4 CSR and FIFO windows. The read-only XIP window is an AXI4 subordinate interface.
- The generated CSR is APB-clocked. Controller serial, AXI XIP, target sample, and target shift timing use their specified independent domains.
- Indirect command format is selected with `qspi_cmd.format`; XIP format is selected with `qspi_xip_cfg.format`. The unused `qspi_ctrl` format bits are reserved. Event crossings use shared `m_vlsit_event_sync` through the QSPI compatibility wrapper.

### Verification status

Verilator lint of `rtl/filelist.f`: 0 errors, 58 warnings. The VLSIT rule check is not clean: 84 errors, 39 warnings (`syn/SYN_REPORT_2026-12-23.md`). The CSR manifest matches the workbook (15 registers, 77 ports). The bug regression in `verification/tests` passes; full functional verification, formal verification, sign-off STA and dynamic power are not done. Timing, area and leakage are pre-layout estimates.

Compile from `rtl/` with `rtl/filelist.f`; it lists every file, including those of the sibling `000_Common` and `001_AsyncGrayFIFO` folders. Define `VLSIT_SYNTHESIS` for synthesis only. Tie `i_scan_mode` to 0 when scan is not used. The earlier `rtl/` source set remains as a comparison baseline.

The `spec/csr/CSR_GENERATED.md` manifest records generator v3.3, the workbook SHA-256, 15 registers, and 77 checked ports. The older `rtl/csr/` manifest is retained with the v2.4 baseline; generated files in both sets are not hand-edited.

### Reference-document licensing

The Synopsys databook conversion in `archive/legacy_qspi_dual_quad_ip_spec/reference/md_doc/` is marked `redistribution: "forbidden"` and excluded by this package's `.gitignore`. The APB and AXI converted sources cited by the HDS remain local-only files in `012_HyperRAM_Controller/reference/md_doc/` and are also ignored by the repository. Do not add those documents to version control.

---

## Tiếng Việt

Thư mục này chứa đặc tả thiết kế hiện hành cho QSPI controller/target, workbook CSR, RTL được sinh, sơ đồ, waveform và ghi chú triển khai. `VLSIT_QSPI_CONTROLLER_HDS.md` là tài liệu yêu cầu thiết kế có giá trị chuẩn. Các bản nháp và phân tích IP nguồn được lưu trong `archive/` và `research/`, không thay thế HDS hiện hành.

### Nội dung thư mục

| Đường dẫn | Mục đích |
|---|---|
| `VLSIT_QSPI_CONTROLLER_HDS.md` | HDS VLSIT hiện hành; workbook CSR là nguồn duy nhất cho định nghĩa thanh ghi phần mềm. |
| `qspi_CSR_Specification_RTL.xlsx` | Workbook CSR hiện hành, trong đó dải bit chọn lane format trong `qspi_ctrl` đã được reserve. |
| `rtl/` | Bộ nguồn baseline cũ và RTL CSR được sinh bằng phiên bản trước. |
| `rtl/` | Bộ nguồn QSPI được refresh, CSR sinh bằng APB-CSR-Generator v3.3; biên dịch bằng `rtl/filelist.f`. |
| `spec/figures/block_diagram/` | Sơ đồ draw.io có thể chỉnh sửa, JSON mô tả sơ đồ và ảnh SVG. |
| `spec/figures/waveforms/` | WaveJSON nguồn, waveform SVG và viewer HTML offline nếu có, cho WF-001 đến WF-018. |
| `lint/` | Log Verilator lint cuối cùng. |
| `RTL_Generation_Plan_For_Approval.md` | Kiến trúc và kế hoạch triển khai đã duyệt. |
| `RTL_Generation_Report.md` | Kết quả RTL, lint, rule-check và trạng thái signoff còn mở. |
| `research/open_core_ip/` | Phân tích OpenCore IP và register inventory trước đây; chỉ dùng làm thông tin tham khảo. |
| `archive/` | Bản nháp đặc tả đã thay thế, sơ đồ/waveform và tài liệu nghiên cứu kèm theo, cùng workbook CSR lịch sử. |
| `reference/README.md` | Vị trí và ghi chú tái phân phối của tài liệu protocol. |

### Cấu hình triển khai hiện hành

- Standard SPI hỗ trợ controller và target; hai vai trò dùng chung chân dữ liệu và không hoạt động đồng thời. Dual, Quad và QPI 4-4-4 chỉ dùng ở controller.
- SoC cấu hình IP qua APB4 CSR và FIFO window. Cửa sổ XIP chỉ đọc sử dụng AXI4 subordinate.
- CSR chạy theo clock APB. Clock controller serial, AXI XIP, target sample và target shift là các miền riêng như mô tả trong HDS.
- Lệnh gián tiếp chọn format bằng `qspi_cmd.format`; XIP chọn format bằng `qspi_xip_cfg.format`. Các bit format không dùng trong `qspi_ctrl` đã được reserve.

### Trạng thái kiểm tra

Verilator lint trên `rtl/filelist.f`: 0 lỗi, 58 cảnh báo. Rule check VLSIT chưa sạch: 84 lỗi, 39 cảnh báo (`syn/SYN_REPORT_2026-12-23.md`). Manifest CSR khớp workbook (15 thanh ghi, 77 port). Bộ test lỗi trong `verification/tests` đều đạt; chưa có functional verification đầy đủ, formal verification, STA sign-off và công suất động. Timing, diện tích và dòng rò là ước lượng trước layout.

Biên dịch từ `rtl/` bằng `rtl/filelist.f`; file này liệt kê đủ mọi file, gồm cả file của thư mục anh em `000_Common` và `001_AsyncGrayFIFO`. Chỉ định nghĩa `VLSIT_SYNTHESIS` khi synthesis. Nối `i_scan_mode` xuống 0 khi không dùng scan. Bộ `rtl/` cũ được giữ làm bản đối chiếu.

### Giấy phép tài liệu tham chiếu

Bản chuyển đổi Markdown của Synopsys databook trong `archive/legacy_qspi_dual_quad_ip_spec/reference/md_doc/` ghi `redistribution: "forbidden"` và bị loại khỏi version control bởi `.gitignore` của package. Tài liệu APB và AXI được HDS viện dẫn vẫn nằm cục bộ trong `012_HyperRAM_Controller/reference/md_doc/` và cũng bị ignore. Không thêm các tài liệu này vào version control.
