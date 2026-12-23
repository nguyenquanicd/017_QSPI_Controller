# RTL IP Report — LEGACY QSPI RTL — Programmable XIP timeout and TX DMA overrun correction — plan version 1

Status: Awaiting user sign-off

## 1. Inputs and scope
| Item | Value |
|---|---|
| RTL directories | `C:\HQuan\102_MyGithub\VLSIT_OPEN_IP_CORE\017_QSPI_Controller\legacy_rtl_v21`; 20 active source files, 24 declared modules |
| Top module | `m_legacy_qspi_wrap` (Makefile selects this; duplicate emacs template excluded) |
| Specification | Not supplied for this RTL revision; behavior derived from source RTL and prior analysis |
| Requirement source | User request in this chat: make XIP AHB read timeout software configurable without changing existing CSR addresses; fix a potential bug |
| Task-start snapshot | `C:\HQuan\102_MyGithub\VLSIT_OPEN_IP_CORE\017_QSPI_Controller\rtl_ip_change_qspi_timeout_20261121\baseline_snapshot`; captured before RTL changes |
| Tools available | Python 3.12, VLSIT RTL scan/report tools and CSR inventory tool; no RTL edits or tests run |
| Analysis limits | Static source inspection; scan does not elaborate compiler directives or generate loops. External synchronizer implementation is absent from this checkout. No simulation, lint, CDC/STA, synthesis or PPA performed. |
| Pre-existing working-tree changes | The parent `017_QSPI_Controller` directory is untracked in its repository at task start; the target RTL snapshot is preserved. No RTL files have been modified for this task. |

## 2. Hierarchy (top-down)
| Level | Instance path | Module | Count at this level | Count basis | Source |
|---:|---|---|---:|---|---|
| 0 | `m_legacy_qspi_wrap` | `m_legacy_qspi_wrap` | 1 | selected top | `m_legacy_qspi_wrap.sv:16` |
| 1 | `m_legacy_qspi_wrap.u_qspi_top` | `m_qspi_top` | 1 | one source instance | `m_legacy_qspi_wrap.sv:198` |
| 2 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_apb_if` | `m_qspi_apb_if` | 1 | one source instance | `m_qspi_top.sv:324` |
| 3 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_apb_if.u_qspi_async_fifo_0` | `m_qspi_async_fifo` | 1 | one source instance | `m_qspi_apb_if.sv:187` |
| 3 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_apb_if.u_qspi_async_fifo_1` | `m_qspi_async_fifo` | 1 | one source instance | `m_qspi_apb_if.sv:204` |
| 2 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_ahb_if` | `m_qspi_ahb_if` | 1 | one source instance | `m_qspi_top.sv:355` |
| 3 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_ahb_if.u_qspi_ahb_cache` | `m_qspi_ahb_cache` | 1 | one source instance | `m_qspi_ahb_if.sv:464` |
| 3 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_ahb_if.u_qspi_async_fifo_0` | `m_qspi_async_fifo` | 1 | one source instance | `m_qspi_ahb_if.sv:482` |
| 3 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_ahb_if.u_qspi_async_fifo_1` | `m_qspi_async_fifo` | 1 | one source instance | `m_qspi_ahb_if.sv:499` |
| 3 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_ahb_if.u_qspi_pulse_sync` | `m_qspi_pulse_sync` | 1 | one source instance | `m_qspi_ahb_if.sv:543` |
| 2 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_dma_if` | `m_qspi_dma_if` | 1 | one source instance | `m_qspi_top.sv:395` |
| 3 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_dma_if.u_qspi_pulse_sync_0` | `m_qspi_pulse_sync` | 1 | one source instance | `m_qspi_dma_if.sv:108` |
| 3 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_dma_if.u_qspi_pulse_sync_1` | `m_qspi_pulse_sync` | 1 | one source instance | `m_qspi_dma_if.sv:119` |
| 2 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_reg_cfg` | `m_qspi_reg_cfg` | 1 | one source instance | `m_qspi_top.sv:416` |
| 2 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_int_gen` | `m_qspi_int_gen` | 1 | one source instance | `m_qspi_top.sv:504` |
| 2 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_mm_ctrl` | `m_qspi_mm_ctrl` | 1 | one source instance | `m_qspi_top.sv:513` |
| 2 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_poll_ctrl` | `m_qspi_poll_ctrl` | 1 | one source instance | `m_qspi_top.sv:543` |
| 2 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_cmd_seq` | `m_qspi_cmd_seq` | 1 | one source instance | `m_qspi_top.sv:572` |
| 2 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_clk_mgr` | `m_qspi_clk_mgr` | 1 | one source instance | `m_qspi_top.sv:637` |
| 3 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_clk_mgr.u_clk_gen` | `m_qspi_clk_gen` | 1 | one source instance | `m_qspi_clk_mgr.sv:298` |
| 3 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_clk_mgr.u_edge_sel` | `m_qspi_edge_sel` | 1 | one source instance | `m_qspi_clk_mgr.sv:317` |
| 2 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_shifter` | `m_qspi_shifter` | 1 | one source instance | `m_qspi_top.sv:666` |
| 3 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_shifter.u_tx_sreg` | `m_qspi_shifter_tx_sreg` | 1 | one source instance | `m_qspi_shifter.sv:391` |
| 3 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_shifter.u_out_reg` | `m_qspi_shifter_out_reg` | 1 | one source instance | `m_qspi_shifter.sv:426` |
| 3 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_shifter.u_cap_reg` | `m_qspi_shifter_cap_reg` | 1 | one source instance | `m_qspi_shifter.sv:465` |
| 3 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_shifter.u_rx_sreg` | `m_qspi_shifter_rx_sreg` | 1 | one source instance | `m_qspi_shifter.sv:476` |
| 2 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_fifo` | `m_qspi_fifo` | 1 | one source instance | `m_qspi_top.sv:710` |
| 3 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_fifo.u_qspi_sync_fifo_0` | `m_qspi_sync_fifo` | 1 | one source instance | `m_qspi_fifo.sv:79` |
| 3 | `m_legacy_qspi_wrap.u_qspi_top.u_qspi_fifo.u_qspi_sync_fifo_1` | `m_qspi_sync_fifo` | 1 | one source instance | `m_qspi_fifo.sv:96` |

| Module | Total instances under the top | Parent modules | Source |
|---|---:|---|---|
| `m_qspi_ahb_cache` | {'total': 1, 'unknown': False} | — | `m_qspi_ahb_cache.sv:22` |
| `m_qspi_ahb_if` | {'total': 1, 'unknown': False} | — | `m_qspi_ahb_if.sv:33` |
| `m_qspi_apb_if` | {'total': 1, 'unknown': False} | — | `m_qspi_apb_if.sv:24` |
| `m_qspi_async_fifo` | {'total': 4, 'unknown': False} | — | `m_qspi_async_fifo.sv:20` |
| `m_qspi_clk_gen` | {'total': 1, 'unknown': False} | — | `m_qspi_clk_gen.sv:19` |
| `m_qspi_clk_mgr` | {'total': 1, 'unknown': False} | — | `m_qspi_clk_mgr.sv:48` |
| `m_qspi_cmd_seq` | {'total': 1, 'unknown': False} | — | `m_qspi_cmd_seq.sv:54` |
| `m_qspi_dma_if` | {'total': 1, 'unknown': False} | — | `m_qspi_dma_if.sv:24` |
| `m_qspi_edge_sel` | {'total': 1, 'unknown': False} | — | `m_qspi_edge_sel.sv:21` |
| `m_qspi_fifo` | {'total': 1, 'unknown': False} | — | `m_qspi_fifo.sv:18` |
| `m_qspi_int_gen` | {'total': 1, 'unknown': False} | — | `m_qspi_int_gen.sv:16` |
| `m_qspi_mm_ctrl` | {'total': 1, 'unknown': False} | — | `m_qspi_mm_ctrl.sv:26` |
| `m_qspi_poll_ctrl` | {'total': 1, 'unknown': False} | — | `m_qspi_poll_ctrl.sv:30` |
| `m_qspi_pulse_sync` | {'total': 3, 'unknown': False} | — | `m_qspi_pulse_sync.sv:21` |
| `m_qspi_reg_cfg` | {'total': 1, 'unknown': False} | — | `m_qspi_reg_cfg.sv:42` |
| `m_qspi_shifter` | {'total': 1, 'unknown': False} | — | `m_qspi_shifter.sv:40` |
| `m_qspi_shifter_cap_reg` | {'total': 1, 'unknown': False} | — | `m_qspi_shifter.sv:908` |
| `m_qspi_shifter_out_reg` | {'total': 1, 'unknown': False} | — | `m_qspi_shifter.sv:886` |
| `m_qspi_shifter_rx_sreg` | {'total': 1, 'unknown': False} | — | `m_qspi_shifter.sv:847` |
| `m_qspi_shifter_tx_sreg` | {'total': 1, 'unknown': False} | — | `m_qspi_shifter.sv:800` |
| `m_qspi_sync_fifo` | {'total': 2, 'unknown': False} | — | `m_qspi_sync_fifo.sv:18` |
| `m_qspi_top` | {'total': 1, 'unknown': False} | — | `m_qspi_top.sv:22` |

Unresolved or unreachable modules:

- Unreachable local module: `m_qspi_bit_sync`; it is defined but not instantiated from the selected top.
- Unresolved external module: `m_legacy_lib_sync_rising_edge_async_reset_n` (10 instance sites before generate expansion; actual synchronizer source is not in this checkout).
- The scanner reports 24 local module definitions and 20 active RTL files. Counts for parameterized generate scopes are not elaborated; see the prior source-grounded analysis for default-depth expansion estimates.

## 3. Block diagrams
### 3.1 TOP block diagram: `m_legacy_qspi_wrap`
```mermaid
%%{init: {"theme": "base", "themeVariables": {"background": "#ffffff", "primaryColor": "#ffffff", "primaryTextColor": "#000000", "primaryBorderColor": "#000000", "lineColor": "#000000", "clusterBkg": "#ffffff", "clusterBorder": "#6a1b9a", "fontFamily": "Arial"}}}%%
flowchart LR
  subgraph TOPBOX["m_legacy_qspi_wrap (m_legacy_qspi_wrap.sv)"]
    direction LR
    u_qspi_top["u_qspi_top<br/>m_qspi_top"]
  end
  PIN(["inputs of m_legacy_qspi_wrap"])
  POUT(["outputs of m_legacy_qspi_wrap"])
  PIN -->|"i_qspi_ahb_haddr, i_qspi_ahb_hsel, i_qspi_ahb_htrans +18"| u_qspi_top
  u_qspi_top -->|"o_qspi_ahb_hrdata, o_qspi_ahb_hreadyout, o_qspi_ahb_hresp +10"| POUT
  classDef inst fill:#ffffff,stroke:#000000,color:#000000;
  classDef pin fill:#6a1b9a,stroke:#000000,color:#ffffff;
  class u_qspi_top inst;
  class PIN,POUT pin;
  style TOPBOX fill:#ffffff,stroke:#6a1b9a,stroke-width:2px
```

### 3.2 Level 1 block diagram: `m_qspi_top`
```mermaid
%%{init: {"theme": "base", "themeVariables": {"background": "#ffffff", "primaryColor": "#ffffff", "primaryTextColor": "#000000", "primaryBorderColor": "#000000", "lineColor": "#000000", "clusterBkg": "#ffffff", "clusterBorder": "#6a1b9a", "fontFamily": "Arial"}}}%%
flowchart LR
  subgraph TOPBOX["m_qspi_top (m_qspi_top.sv)"]
    direction LR
    u_qspi_apb_if["u_qspi_apb_if<br/>m_qspi_apb_if"]
    u_qspi_ahb_if["u_qspi_ahb_if<br/>m_qspi_ahb_if"]
    u_qspi_dma_if["u_qspi_dma_if<br/>m_qspi_dma_if"]
    u_qspi_reg_cfg["u_qspi_reg_cfg<br/>m_qspi_reg_cfg"]
    u_qspi_int_gen["u_qspi_int_gen<br/>m_qspi_int_gen"]
    u_qspi_mm_ctrl["u_qspi_mm_ctrl<br/>m_qspi_mm_ctrl"]
    u_qspi_poll_ctrl["u_qspi_poll_ctrl<br/>m_qspi_poll_ctrl"]
    u_qspi_cmd_seq["u_qspi_cmd_seq<br/>m_qspi_cmd_seq"]
    u_qspi_clk_mgr["u_qspi_clk_mgr<br/>m_qspi_clk_mgr"]
    u_qspi_shifter["u_qspi_shifter<br/>m_qspi_shifter"]
    u_qspi_fifo["u_qspi_fifo<br/>m_qspi_fifo"]
  end
  PIN(["inputs of m_qspi_top"])
  POUT(["outputs of m_qspi_top"])
  u_qspi_ahb_if -->|"w_mm_cmd_addr, w_mm_cmd_len, w_mm_cmd_valid +2"| u_qspi_mm_ctrl
  u_qspi_ahb_if -->|"w_cache_en_applied, w_cache_flush_busy"| u_qspi_reg_cfg
  u_qspi_apb_if -->|"w_apb_req_addr, w_apb_req_valid, w_apb_req_wdata +2"| u_qspi_reg_cfg
  u_qspi_clk_mgr -->|"w_clk_ph_ready, w_csn_hold, w_csn_idle"| u_qspi_cmd_seq
  u_qspi_clk_mgr -->|"w_clk_cfg_ready"| u_qspi_reg_cfg
  u_qspi_clk_mgr -->|"w_clk_ph_ready, w_launch, w_sample"| u_qspi_shifter
  u_qspi_cmd_seq -->|"w_clk_ph_ddr, w_clk_ph_end, w_clk_ph_valid +3"| u_qspi_clk_mgr
  u_qspi_cmd_seq -->|"w_cs_busy, w_mm_trig_ready"| u_qspi_mm_ctrl
  u_qspi_cmd_seq -->|"w_cs_busy, w_poll_trig_ready"| u_qspi_poll_ctrl
  u_qspi_cmd_seq -->|"w_cs_abort_done, w_cs_busy, w_cs_xfer_done +2"| u_qspi_reg_cfg
  u_qspi_cmd_seq -->|"w_csn_frame, w_ph_direction, w_ph_dummy_cycle +14"| u_qspi_shifter
  u_qspi_dma_if -->|"w_dma_rx_clr, w_dma_tx_clr"| u_qspi_reg_cfg
  u_qspi_fifo -->|"w_mm_rx_empty, w_mm_rx_rdata"| u_qspi_mm_ctrl
  u_qspi_fifo -->|"w_rx_empty, w_rx_level, w_rx_rdata +2"| u_qspi_reg_cfg
  u_qspi_fifo -->|"w_rx_full, w_tx_empty, w_tx_rdata"| u_qspi_shifter
  u_qspi_mm_ctrl -->|"w_mm_cmd_ready, w_mm_rdata, w_mm_rdata_err +1"| u_qspi_ahb_if
  u_qspi_mm_ctrl -->|"w_mm_trig_addr, w_mm_trig_len, w_mm_trig_valid"| u_qspi_cmd_seq
  u_qspi_mm_ctrl -->|"w_mm_rx_owner, w_mm_rx_pop"| u_qspi_fifo
  u_qspi_mm_ctrl -->|"w_mm_tef_set"| u_qspi_reg_cfg
  u_qspi_poll_ctrl -->|"w_poll_trig_valid"| u_qspi_cmd_seq
  u_qspi_poll_ctrl -->|"w_poll_smf_set, w_poll_start_ready, w_poll_status +2"| u_qspi_reg_cfg
  u_qspi_poll_ctrl -->|"w_st_ready"| u_qspi_shifter
  u_qspi_reg_cfg -->|"w_cache_en, w_cache_flush, w_cfg_fsize +1"| u_qspi_ahb_if
  u_qspi_reg_cfg -->|"w_apb_req_ready, w_apb_rsp_err, w_apb_rsp_rdata +1"| u_qspi_apb_if
  u_qspi_reg_cfg -->|"w_cfg_csh, w_cfg_csidle, w_cfg_css +3"| u_qspi_clk_mgr
  u_qspi_reg_cfg -->|"w_abort, w_cfg_abmode, w_cfg_absize +17"| u_qspi_cmd_seq
  u_qspi_reg_cfg -->|"w_abort, w_dma_rx_cond, w_dma_tx_cond"| u_qspi_dma_if
  u_qspi_reg_cfg -->|"w_abort, w_rx_pop, w_tx_push +1"| u_qspi_fifo
  u_qspi_reg_cfg -->|"w_int_en, w_int_flags"| u_qspi_int_gen
  u_qspi_reg_cfg -->|"w_abort, w_mm_en, w_prescaler_err"| u_qspi_mm_ctrl
  u_qspi_reg_cfg -->|"w_abort, w_poll_apms, w_poll_ena +8"| u_qspi_poll_ctrl
  u_qspi_reg_cfg -->|"w_abort, w_cfg_fsize"| u_qspi_shifter
  u_qspi_shifter -->|"w_ph_done, w_sclk_en, w_sclk_pause"| u_qspi_clk_mgr
  u_qspi_shifter -->|"w_ph_done, w_ph_ready"| u_qspi_cmd_seq
  u_qspi_shifter -->|"w_rx_push, w_rx_wdata, w_tx_pop"| u_qspi_fifo
  u_qspi_shifter -->|"w_st_data, w_st_valid"| u_qspi_poll_ctrl
  PIN -->|"i_ahb_haddr, i_ahb_hsel, i_ahb_htrans +6"| u_qspi_ahb_if
  PIN -->|"i_apb_paddr, i_apb_penable, i_apb_psel +6"| u_qspi_apb_if
  PIN -->|"i_clk_qspi, i_rst_n_qspi"| u_qspi_clk_mgr
  PIN -->|"i_clk_qspi, i_rst_n_qspi"| u_qspi_cmd_seq
  PIN -->|"i_clk_dma, i_clk_qspi, i_dma_rx_clr +3"| u_qspi_dma_if
  PIN -->|"i_clk_qspi, i_rst_n_qspi"| u_qspi_fifo
  PIN -->|"i_clk_qspi, i_rst_n_qspi"| u_qspi_int_gen
  PIN -->|"i_clk_qspi, i_rst_n_qspi"| u_qspi_mm_ctrl
  PIN -->|"i_clk_qspi, i_rst_n_qspi"| u_qspi_poll_ctrl
  PIN -->|"i_clk_qspi, i_rst_n_qspi"| u_qspi_reg_cfg
  PIN -->|"i_clk_qspi, i_miso, i_rst_n_qspi"| u_qspi_shifter
  u_qspi_ahb_if -->|"o_ahb_hrdata, o_ahb_hreadyout, o_ahb_hresp"| POUT
  u_qspi_apb_if -->|"o_apb_prdata, o_apb_pready, o_apb_pslverr"| POUT
  u_qspi_clk_mgr -->|"o_sclk"| POUT
  u_qspi_cmd_seq -->|"o_csn"| POUT
  u_qspi_dma_if -->|"o_dma_rx_req, o_dma_tx_req"| POUT
  u_qspi_int_gen -->|"o_int_irq"| POUT
  u_qspi_shifter -->|"o_mosi, o_oe"| POUT
  classDef inst fill:#ffffff,stroke:#000000,color:#000000;
  classDef pin fill:#6a1b9a,stroke:#000000,color:#ffffff;
  class u_qspi_apb_if,u_qspi_ahb_if,u_qspi_dma_if,u_qspi_reg_cfg,u_qspi_int_gen,u_qspi_mm_ctrl,u_qspi_poll_ctrl,u_qspi_cmd_seq,u_qspi_clk_mgr,u_qspi_shifter,u_qspi_fifo inst;
  class PIN,POUT pin;
  style TOPBOX fill:#ffffff,stroke:#6a1b9a,stroke-width:2px
```

### 3.3.1 Level 2 block diagram: `m_qspi_apb_if`
```mermaid
%%{init: {"theme": "base", "themeVariables": {"background": "#ffffff", "primaryColor": "#ffffff", "primaryTextColor": "#000000", "primaryBorderColor": "#000000", "lineColor": "#000000", "clusterBkg": "#ffffff", "clusterBorder": "#6a1b9a", "fontFamily": "Arial"}}}%%
flowchart LR
  subgraph TOPBOX["m_qspi_apb_if (m_qspi_apb_if.sv)"]
    direction LR
    u_qspi_async_fifo_0["u_qspi_async_fifo_0<br/>m_qspi_async_fifo"]
    u_qspi_async_fifo_1["u_qspi_async_fifo_1<br/>m_qspi_async_fifo"]
  end
  PIN(["inputs of m_qspi_apb_if"])
  POUT(["outputs of m_qspi_apb_if"])
  PIN -->|"i_clk_apb, i_clk_qspi, i_rst_n_apb +1"| u_qspi_async_fifo_0
  PIN -->|"i_apb_rsp_err, i_apb_rsp_rdata, i_clk_apb +3"| u_qspi_async_fifo_1
  classDef inst fill:#ffffff,stroke:#000000,color:#000000;
  classDef pin fill:#6a1b9a,stroke:#000000,color:#ffffff;
  class u_qspi_async_fifo_0,u_qspi_async_fifo_1 inst;
  class PIN,POUT pin;
  style TOPBOX fill:#ffffff,stroke:#6a1b9a,stroke-width:2px
```

### 3.3.2 Level 2 block diagram: `m_qspi_ahb_if`
```mermaid
%%{init: {"theme": "base", "themeVariables": {"background": "#ffffff", "primaryColor": "#ffffff", "primaryTextColor": "#000000", "primaryBorderColor": "#000000", "lineColor": "#000000", "clusterBkg": "#ffffff", "clusterBorder": "#6a1b9a", "fontFamily": "Arial"}}}%%
flowchart LR
  subgraph TOPBOX["m_qspi_ahb_if (m_qspi_ahb_if.sv)"]
    direction LR
    u_qspi_ahb_cache["u_qspi_ahb_cache<br/>m_qspi_ahb_cache"]
    u_qspi_async_fifo_0["u_qspi_async_fifo_0<br/>m_qspi_async_fifo"]
    u_qspi_async_fifo_1["u_qspi_async_fifo_1<br/>m_qspi_async_fifo"]
    u_qspi_pulse_sync["u_qspi_pulse_sync<br/>m_qspi_pulse_sync"]
  end
  PIN(["inputs of m_qspi_ahb_if"])
  POUT(["outputs of m_qspi_ahb_if"])
  PIN -->|"i_clk_ahb, i_rst_n_ahb"| u_qspi_ahb_cache
  PIN -->|"i_clk_ahb, i_clk_qspi, i_mm_cmd_ready +2"| u_qspi_async_fifo_0
  PIN -->|"i_clk_ahb, i_clk_qspi, i_mm_rdata +4"| u_qspi_async_fifo_1
  PIN -->|"i_cache_flush, i_clk_ahb, i_clk_qspi +2"| u_qspi_pulse_sync
  u_qspi_pulse_sync -->|"o_cache_flush_busy"| POUT
  classDef inst fill:#ffffff,stroke:#000000,color:#000000;
  classDef pin fill:#6a1b9a,stroke:#000000,color:#ffffff;
  class u_qspi_ahb_cache,u_qspi_async_fifo_0,u_qspi_async_fifo_1,u_qspi_pulse_sync inst;
  class PIN,POUT pin;
  style TOPBOX fill:#ffffff,stroke:#6a1b9a,stroke-width:2px
```

### 3.3.3 Level 2 block diagram: `m_qspi_dma_if`
```mermaid
%%{init: {"theme": "base", "themeVariables": {"background": "#ffffff", "primaryColor": "#ffffff", "primaryTextColor": "#000000", "primaryBorderColor": "#000000", "lineColor": "#000000", "clusterBkg": "#ffffff", "clusterBorder": "#6a1b9a", "fontFamily": "Arial"}}}%%
flowchart LR
  subgraph TOPBOX["m_qspi_dma_if (m_qspi_dma_if.sv)"]
    direction LR
    u_qspi_pulse_sync_0["u_qspi_pulse_sync_0<br/>m_qspi_pulse_sync"]
    u_qspi_pulse_sync_1["u_qspi_pulse_sync_1<br/>m_qspi_pulse_sync"]
  end
  PIN(["inputs of m_qspi_dma_if"])
  POUT(["outputs of m_qspi_dma_if"])
  PIN -->|"i_clk_dma, i_clk_qspi, i_dma_tx_clr +2"| u_qspi_pulse_sync_0
  PIN -->|"i_clk_dma, i_clk_qspi, i_dma_rx_clr +2"| u_qspi_pulse_sync_1
  u_qspi_pulse_sync_0 -->|"o_dma_tx_clr"| POUT
  u_qspi_pulse_sync_1 -->|"o_dma_rx_clr"| POUT
  classDef inst fill:#ffffff,stroke:#000000,color:#000000;
  classDef pin fill:#6a1b9a,stroke:#000000,color:#ffffff;
  class u_qspi_pulse_sync_0,u_qspi_pulse_sync_1 inst;
  class PIN,POUT pin;
  style TOPBOX fill:#ffffff,stroke:#6a1b9a,stroke-width:2px
```

### 3.3.4 Level 2 block diagram: `m_qspi_clk_mgr`
```mermaid
%%{init: {"theme": "base", "themeVariables": {"background": "#ffffff", "primaryColor": "#ffffff", "primaryTextColor": "#000000", "primaryBorderColor": "#000000", "lineColor": "#000000", "clusterBkg": "#ffffff", "clusterBorder": "#6a1b9a", "fontFamily": "Arial"}}}%%
flowchart LR
  subgraph TOPBOX["m_qspi_clk_mgr (m_qspi_clk_mgr.sv)"]
    direction LR
    u_clk_gen["u_clk_gen<br/>m_qspi_clk_gen"]
    u_edge_sel["u_edge_sel<br/>m_qspi_edge_sel"]
  end
  PIN(["inputs of m_qspi_clk_mgr"])
  POUT(["outputs of m_qspi_clk_mgr"])
  u_clk_gen -->|"spi_sclk"| u_edge_sel
  PIN -->|"i_clk_qspi, i_csn_frame, i_rst_n_qspi"| u_clk_gen
  PIN -->|"i_clk_qspi, i_csn_frame, i_rst_n_qspi +1"| u_edge_sel
  u_edge_sel -->|"o_launch, o_sample"| POUT
  classDef inst fill:#ffffff,stroke:#000000,color:#000000;
  classDef pin fill:#6a1b9a,stroke:#000000,color:#ffffff;
  class u_clk_gen,u_edge_sel inst;
  class PIN,POUT pin;
  style TOPBOX fill:#ffffff,stroke:#6a1b9a,stroke-width:2px
```

### 3.3.5 Level 2 block diagram: `m_qspi_shifter`
```mermaid
%%{init: {"theme": "base", "themeVariables": {"background": "#ffffff", "primaryColor": "#ffffff", "primaryTextColor": "#000000", "primaryBorderColor": "#000000", "lineColor": "#000000", "clusterBkg": "#ffffff", "clusterBorder": "#6a1b9a", "fontFamily": "Arial"}}}%%
flowchart LR
  subgraph TOPBOX["m_qspi_shifter (m_qspi_shifter.sv)"]
    direction LR
    u_tx_sreg["u_tx_sreg<br/>m_qspi_shifter_tx_sreg"]
    u_out_reg["u_out_reg<br/>m_qspi_shifter_out_reg"]
    u_cap_reg["u_cap_reg<br/>m_qspi_shifter_cap_reg"]
    u_rx_sreg["u_rx_sreg<br/>m_qspi_shifter_rx_sreg"]
  end
  PIN(["inputs of m_qspi_shifter"])
  POUT(["outputs of m_qspi_shifter"])
  u_cap_reg -->|"w_cap_shift_left"| u_rx_sreg
  PIN -->|"i_clk_qspi, i_miso, i_rst_n_qspi"| u_cap_reg
  PIN -->|"i_clk_qspi, i_rst_n_qspi"| u_out_reg
  PIN -->|"i_clk_qspi, i_rst_n_qspi"| u_rx_sreg
  PIN -->|"i_clk_qspi, i_rst_n_qspi"| u_tx_sreg
  u_out_reg -->|"o_mosi"| POUT
  classDef inst fill:#ffffff,stroke:#000000,color:#000000;
  classDef pin fill:#6a1b9a,stroke:#000000,color:#ffffff;
  class u_tx_sreg,u_out_reg,u_cap_reg,u_rx_sreg inst;
  class PIN,POUT pin;
  style TOPBOX fill:#ffffff,stroke:#6a1b9a,stroke-width:2px
```

### 3.3.6 Level 2 block diagram: `m_qspi_fifo`
```mermaid
%%{init: {"theme": "base", "themeVariables": {"background": "#ffffff", "primaryColor": "#ffffff", "primaryTextColor": "#000000", "primaryBorderColor": "#000000", "lineColor": "#000000", "clusterBkg": "#ffffff", "clusterBorder": "#6a1b9a", "fontFamily": "Arial"}}}%%
flowchart LR
  subgraph TOPBOX["m_qspi_fifo (m_qspi_fifo.sv)"]
    direction LR
    u_qspi_sync_fifo_0["u_qspi_sync_fifo_0<br/>m_qspi_sync_fifo"]
    u_qspi_sync_fifo_1["u_qspi_sync_fifo_1<br/>m_qspi_sync_fifo"]
  end
  PIN(["inputs of m_qspi_fifo"])
  POUT(["outputs of m_qspi_fifo"])
  PIN -->|"i_abort, i_clk_qspi, i_rst_n_qspi +3"| u_qspi_sync_fifo_0
  PIN -->|"i_abort, i_clk_qspi, i_rst_n_qspi +2"| u_qspi_sync_fifo_1
  u_qspi_sync_fifo_0 -->|"o_tx_empty, o_tx_full, o_tx_level +1"| POUT
  u_qspi_sync_fifo_1 -->|"o_rx_full, o_rx_level"| POUT
  classDef inst fill:#ffffff,stroke:#000000,color:#000000;
  classDef pin fill:#6a1b9a,stroke:#000000,color:#ffffff;
  class u_qspi_sync_fifo_0,u_qspi_sync_fifo_1 inst;
  class PIN,POUT pin;
  style TOPBOX fill:#ffffff,stroke:#6a1b9a,stroke-width:2px
```

### 3.4 draw.io diagram
[C:\HQuan\102_MyGithub\VLSIT_OPEN_IP_CORE\017_QSPI_Controller\legacy_rtl_v21\vlsit_rtl_hierarchy.drawio](C:\HQuan\102_MyGithub\VLSIT_OPEN_IP_CORE\017_QSPI_Controller\legacy_rtl_v21\vlsit_rtl_hierarchy.drawio) — existing two-tab hierarchy/interface diagram; this change plan does not edit it.

## 4. Functional analysis by instance
This table describes connected roles in the selected design. Child blocks exchange signals through their parent; cross-clock transfers are listed where applicable.

| Instance (path) | Module | Role in the IP | Receives from | Sends to | Behavior across the interface | Evidence |
|---|---|---|---|---|---|---|
| `u_qspi_top` | `m_qspi_top` | Top integration for APB, AHB XIP, QSPI engine, IRQ and DMA. | wrapper APB/AHB/DMA/pad pins | all direct functional children | Routes configuration/status in the QSPI domain; APB, AHB, QSPI and DMA clocks are distinct. | `m_legacy_qspi_wrap.sv:198; m_qspi_top.sv:324-710` |
| `u_qspi_top.u_qspi_apb_if` | `m_qspi_apb_if` | APB completer and asynchronous request/response bridge. | wrapper APB pins | u_qspi_reg_cfg through async FIFOs | APB setup/access is converted to request/response transactions across PCLK→QSPI clock. | `m_qspi_top.sv:324; m_qspi_apb_if.sv:116-204` |
| `u_qspi_top.u_qspi_ahb_if` | `m_qspi_ahb_if` | Read-only XIP AHB-like interface with cache, prefetch and timeout. | wrapper AHB pins; QSPI XIP control/data | u_qspi_mm_ctrl and AHB response pins | Miss fetch uses async command/data FIFOs; timeout ends stalled reads with the two-cycle ERROR response. | `m_qspi_top.sv:355; m_qspi_ahb_if.sv:217-379,464-543` |
| `u_qspi_top.u_qspi_dma_if` | `m_qspi_dma_if` | TX/RX DMA request and clear CDC. | u_qspi_reg_cfg conditions and external DMA clear pins | external DMA request pins and u_qspi_reg_cfg clear pulses | Level conditions cross QSPI→DMA; clear pulses return through toggle/ack synchronizers. | `m_qspi_top.sv:395; m_qspi_dma_if.sv:66-129` |
| `u_qspi_top.u_qspi_reg_cfg` | `m_qspi_reg_cfg` | CSR file, transfer triggers, FIFO side effects, flags and DMA byte accounting. | APB bridge, FIFO, sequencer, polling and cache status | QSPI engine configuration, APB response, IRQ and DMA conditions | APB register requests are accepted once; mapped CSR side effects update QSPI-domain state. | `m_qspi_top.sv:416; m_qspi_reg_cfg.sv:318-368,471-568,716-832` |
| `u_qspi_top.u_qspi_int_gen` | `m_qspi_int_gen` | Registered interrupt aggregation. | u_qspi_reg_cfg raw flags and enables | wrapper IRQ output | Enabled flags are ORed and registered as a level interrupt. | `m_qspi_top.sv:504; m_qspi_int_gen.sv` |
| `u_qspi_top.u_qspi_mm_ctrl` | `m_qspi_mm_ctrl` | Converts AHB misses to flash reads and returns received data. | u_qspi_ahb_if fetch commands; sequencer/shifter/FIFO handshakes | u_qspi_ahb_if response data/error | XIP read transactions use valid/ready and FIFO ownership; state sequence IDLE/TRIG/XFER/ERR. | `m_qspi_top.sv:513; m_qspi_mm_ctrl.sv` |
| `u_qspi_top.u_qspi_poll_ctrl` | `m_qspi_poll_ctrl` | Automated flash status polling with mask, compare, interval and timeout. | u_qspi_reg_cfg and QSPI status stream | sequencer triggers and CSR status flags | Poll read and result handshakes are in QSPI clock; timeout is the separate PTR/CR.PTCEN function. | `m_qspi_top.sv:543; m_qspi_poll_ctrl.sv` |
| `u_qspi_top.u_qspi_cmd_seq` | `m_qspi_cmd_seq` | Selects transfer trigger, snapshots registers, emits serial phase descriptors. | reg_cfg, polling and XIP trigger interfaces | shifter, clock manager and FIFO | Valid/ready phase sequencing preserves command/address/alternate/dummy/data order. | `m_qspi_top.sv:572; m_qspi_cmd_seq.sv` |
| `u_qspi_top.u_qspi_clk_mgr` | `m_qspi_clk_mgr` | Safe-boundary clock divider/mode setup and serial edge timing. | sequencer phase controls and QSPI reference clock | clock generator, edge selector and shifter strobes | Generates launch/sample timing; this RTL ties master select active and supports only modes 0 and 3. | `m_qspi_top.sv:637; m_qspi_clk_mgr.sv:134-138,298-317` |
| `u_qspi_top.u_qspi_shifter` | `m_qspi_shifter` | 1/2/4-lane SDR/DDR phase shifter and FIFO handshake. | sequencer descriptors, clock strobes, TX FIFO and pad input | pad IO/OE, RX FIFO and phase completion | Serial SCLK pauses on FIFO conditions; phase valid/ready coordinates sequencer and shifter. | `m_qspi_top.sv:666; m_qspi_shifter.sv:391-476` |
| `u_qspi_top.u_qspi_fifo` | `m_qspi_fifo` | TX/RX synchronous FIFO wrapper with RX owner selection. | reg_cfg, shifter and XIP controller | reg_cfg, shifter and XIP controller | Push/pop are single QSPI clock; RX data owner arbitrates APB indirect reads versus XIP. | `m_qspi_top.sv:710; m_qspi_fifo.sv:79-96` |
| `m_legacy_qspi_wrap.u_qspi_top.u_qspi_apb_if.u_qspi_async_fifo_0` | `m_qspi_async_fifo` | Dual-clock FIFO with Gray-pointer CDC. | `m_qspi_apb_if` parent interface and control/data pins. | `m_qspi_apb_if` parent interface. | Synchronous to the clock/reset inputs of the parent instance; exact handshake is the named valid/ready, push/pop or pointer interface. | `m_qspi_apb_if.sv:187` |
| `m_legacy_qspi_wrap.u_qspi_top.u_qspi_apb_if.u_qspi_async_fifo_1` | `m_qspi_async_fifo` | Dual-clock FIFO with Gray-pointer CDC. | `m_qspi_apb_if` parent interface and control/data pins. | `m_qspi_apb_if` parent interface. | Synchronous to the clock/reset inputs of the parent instance; exact handshake is the named valid/ready, push/pop or pointer interface. | `m_qspi_apb_if.sv:204` |
| `m_legacy_qspi_wrap.u_qspi_top.u_qspi_ahb_if.u_qspi_async_fifo_0` | `m_qspi_async_fifo` | Dual-clock FIFO with Gray-pointer CDC. | `m_qspi_ahb_if` parent interface and control/data pins. | `m_qspi_ahb_if` parent interface. | Synchronous to the clock/reset inputs of the parent instance; exact handshake is the named valid/ready, push/pop or pointer interface. | `m_qspi_ahb_if.sv:482` |
| `m_legacy_qspi_wrap.u_qspi_top.u_qspi_ahb_if.u_qspi_async_fifo_1` | `m_qspi_async_fifo` | Dual-clock FIFO with Gray-pointer CDC. | `m_qspi_ahb_if` parent interface and control/data pins. | `m_qspi_ahb_if` parent interface. | Synchronous to the clock/reset inputs of the parent instance; exact handshake is the named valid/ready, push/pop or pointer interface. | `m_qspi_ahb_if.sv:499` |
| `m_legacy_qspi_wrap.u_qspi_top.u_qspi_ahb_if.u_qspi_ahb_cache` | `m_qspi_ahb_cache` | Tag/valid/data cache used by XIP hit and fill paths. | `m_qspi_ahb_if` parent interface and control/data pins. | `m_qspi_ahb_if` parent interface. | Synchronous to the clock/reset inputs of the parent instance; exact handshake is the named valid/ready, push/pop or pointer interface. | `m_qspi_ahb_if.sv:464` |
| `m_legacy_qspi_wrap.u_qspi_top.u_qspi_ahb_if.u_qspi_pulse_sync` | `m_qspi_pulse_sync` | Toggle/ack pulse CDC used for clear and cache control. | `m_qspi_ahb_if` parent interface and control/data pins. | `m_qspi_ahb_if` parent interface. | Synchronous to the clock/reset inputs of the parent instance; exact handshake is the named valid/ready, push/pop or pointer interface. | `m_qspi_ahb_if.sv:543` |
| `m_legacy_qspi_wrap.u_qspi_top.u_qspi_dma_if.u_qspi_pulse_sync_0` | `m_qspi_pulse_sync` | Toggle/ack pulse CDC used for clear and cache control. | `m_qspi_dma_if` parent interface and control/data pins. | `m_qspi_dma_if` parent interface. | Synchronous to the clock/reset inputs of the parent instance; exact handshake is the named valid/ready, push/pop or pointer interface. | `m_qspi_dma_if.sv:108` |
| `m_legacy_qspi_wrap.u_qspi_top.u_qspi_dma_if.u_qspi_pulse_sync_1` | `m_qspi_pulse_sync` | Toggle/ack pulse CDC used for clear and cache control. | `m_qspi_dma_if` parent interface and control/data pins. | `m_qspi_dma_if` parent interface. | Synchronous to the clock/reset inputs of the parent instance; exact handshake is the named valid/ready, push/pop or pointer interface. | `m_qspi_dma_if.sv:119` |
| `m_legacy_qspi_wrap.u_qspi_top.u_qspi_fifo.u_qspi_sync_fifo_0` | `m_qspi_sync_fifo` | Single-clock FIFO with guarded push/pop. | `m_qspi_fifo` parent interface and control/data pins. | `m_qspi_fifo` parent interface. | Synchronous to the clock/reset inputs of the parent instance; exact handshake is the named valid/ready, push/pop or pointer interface. | `m_qspi_fifo.sv:79` |
| `m_legacy_qspi_wrap.u_qspi_top.u_qspi_fifo.u_qspi_sync_fifo_1` | `m_qspi_sync_fifo` | Single-clock FIFO with guarded push/pop. | `m_qspi_fifo` parent interface and control/data pins. | `m_qspi_fifo` parent interface. | Synchronous to the clock/reset inputs of the parent instance; exact handshake is the named valid/ready, push/pop or pointer interface. | `m_qspi_fifo.sv:96` |
| `m_legacy_qspi_wrap.u_qspi_top.u_qspi_clk_mgr.u_clk_gen` | `m_qspi_clk_gen` | Divider counter and registered SCLK generator. | `m_qspi_clk_mgr` parent interface and control/data pins. | `m_qspi_clk_mgr` parent interface. | Synchronous to the clock/reset inputs of the parent instance; exact handshake is the named valid/ready, push/pop or pointer interface. | `m_qspi_clk_mgr.sv:298` |
| `m_legacy_qspi_wrap.u_qspi_top.u_qspi_clk_mgr.u_edge_sel` | `m_qspi_edge_sel` | SDR/DDR launch/sample edge selection. | `m_qspi_clk_mgr` parent interface and control/data pins. | `m_qspi_clk_mgr` parent interface. | Synchronous to the clock/reset inputs of the parent instance; exact handshake is the named valid/ready, push/pop or pointer interface. | `m_qspi_clk_mgr.sv:317` |
| `m_legacy_qspi_wrap.u_qspi_top.u_qspi_shifter.u_tx_sreg` | `m_qspi_shifter_tx_sreg` | TX shift-register stage. | `m_qspi_shifter` parent interface and control/data pins. | `m_qspi_shifter` parent interface. | Synchronous to the clock/reset inputs of the parent instance; exact handshake is the named valid/ready, push/pop or pointer interface. | `m_qspi_shifter.sv:391` |
| `m_legacy_qspi_wrap.u_qspi_top.u_qspi_shifter.u_out_reg` | `m_qspi_shifter_out_reg` | Registered four-line pad output stage. | `m_qspi_shifter` parent interface and control/data pins. | `m_qspi_shifter` parent interface. | Synchronous to the clock/reset inputs of the parent instance; exact handshake is the named valid/ready, push/pop or pointer interface. | `m_qspi_shifter.sv:426` |
| `m_legacy_qspi_wrap.u_qspi_top.u_qspi_shifter.u_cap_reg` | `m_qspi_shifter_cap_reg` | Input-line capture stage. | `m_qspi_shifter` parent interface and control/data pins. | `m_qspi_shifter` parent interface. | Synchronous to the clock/reset inputs of the parent instance; exact handshake is the named valid/ready, push/pop or pointer interface. | `m_qspi_shifter.sv:465` |
| `m_legacy_qspi_wrap.u_qspi_top.u_qspi_shifter.u_rx_sreg` | `m_qspi_shifter_rx_sreg` | RX word assembly stage. | `m_qspi_shifter` parent interface and control/data pins. | `m_qspi_shifter` parent interface. | Synchronous to the clock/reset inputs of the parent instance; exact handshake is the named valid/ready, push/pop or pointer interface. | `m_qspi_shifter.sv:476` |

## 5. Module interfaces and signals
Port inventory below is taken from declarations in `scan.json`; scalar widths are shown as 1. Internal names identify the signal purpose. Clock and reset domains are inferred from the port name and instance connections.
### 5.1 `m_legacy_qspi_wrap`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_qspi_clk` | input | `1` | i_qspi_clk clock | clock | custom internal signal | Input clock named `i_qspi_clk`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_rst_n` | input | `1` | i_qspi_rst_n reset | active-low reset | custom internal signal | Input active-low reset named `i_qspi_rst_n`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_pclk` | input | `1` | i_qspi_pclk clock | clock | custom internal signal | Input clock named `i_qspi_pclk`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_preset_n` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_qspi_preset_n`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_apb_paddr` | input | `[PARA_APB_ADDR_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_qspi_apb_paddr`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_apb_penable` | input | `1` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_qspi_apb_penable`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_apb_psel` | input | `1` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_qspi_apb_psel`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_apb_pwdata` | input | `[PARA_APB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_qspi_apb_pwdata`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_apb_pwrite` | input | `1` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_qspi_apb_pwrite`. | `m_legacy_qspi_wrap.sv:76` |
| `o_qspi_apb_prdata` | output | `[PARA_APB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Output data or configuration named `o_qspi_apb_prdata`. | `m_legacy_qspi_wrap.sv:76` |
| `o_qspi_apb_pready` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_qspi_apb_pready`. | `m_legacy_qspi_wrap.sv:76` |
| `o_qspi_apb_pslverr` | output | `1` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Output data or configuration named `o_qspi_apb_pslverr`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_hclk` | input | `1` | i_qspi_hclk clock | clock | custom internal signal | Input clock named `i_qspi_hclk`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_hreset_n` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_qspi_hreset_n`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_ahb_haddr` | input | `[PARA_AHB_ADDR_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | AHB-like interface | Input data or configuration named `i_qspi_ahb_haddr`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_ahb_hsel` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_qspi_ahb_hsel`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_ahb_htrans` | input | `[1:0]` | module-local; see clock/reset inputs | data or configuration | AHB-like interface | Input data or configuration named `i_qspi_ahb_htrans`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_ahb_hwdata` | input | `[PARA_AHB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_qspi_ahb_hwdata`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_ahb_hwrite` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_qspi_ahb_hwrite`. | `m_legacy_qspi_wrap.sv:76` |
| `o_qspi_ahb_hrdata` | output | `[PARA_AHB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_qspi_ahb_hrdata`. | `m_legacy_qspi_wrap.sv:76` |
| `o_qspi_ahb_hreadyout` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_qspi_ahb_hreadyout`. | `m_legacy_qspi_wrap.sv:76` |
| `o_qspi_ahb_hresp` | output | `1` | module-local; see clock/reset inputs | data or configuration | AHB-like interface | Output data or configuration named `o_qspi_ahb_hresp`. | `m_legacy_qspi_wrap.sv:76` |
| `o_qspi_int_irq` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_qspi_int_irq`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_dma_clk` | input | `1` | i_qspi_dma_clk clock | clock | DMA request/clear handshake | Input clock named `i_qspi_dma_clk`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_dma_rst_n` | input | `1` | i_qspi_dma_rst_n reset | active-low reset | DMA request/clear handshake | Input active-low reset named `i_qspi_dma_rst_n`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_dma_rx_clr` | input | `1` | module-local; see clock/reset inputs | control/handshake | DMA request/clear handshake | Input control/handshake named `i_qspi_dma_rx_clr`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_dma_tx_clr` | input | `1` | module-local; see clock/reset inputs | control/handshake | DMA request/clear handshake | Input control/handshake named `i_qspi_dma_tx_clr`. | `m_legacy_qspi_wrap.sv:76` |
| `o_qspi_dma_rx_req` | output | `1` | module-local; see clock/reset inputs | control/handshake | DMA request/clear handshake | Output control/handshake named `o_qspi_dma_rx_req`. | `m_legacy_qspi_wrap.sv:76` |
| `o_qspi_dma_tx_req` | output | `1` | module-local; see clock/reset inputs | control/handshake | DMA request/clear handshake | Output control/handshake named `o_qspi_dma_tx_req`. | `m_legacy_qspi_wrap.sv:76` |
| `o_qspi_pad_cs_n` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_qspi_pad_cs_n`. | `m_legacy_qspi_wrap.sv:76` |
| `o_qspi_pad_io` | output | `[3:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_qspi_pad_io`. | `m_legacy_qspi_wrap.sv:76` |
| `o_qspi_pad_io_oe` | output | `[3:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_qspi_pad_io_oe`. | `m_legacy_qspi_wrap.sv:76` |
| `o_qspi_pad_sclk` | output | `1` | o_qspi_pad_sclk clock | clock | QSPI serial pins/control | Output clock named `o_qspi_pad_sclk`. | `m_legacy_qspi_wrap.sv:76` |
| `i_qspi_pad_io` | input | `[3:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_qspi_pad_io`. | `m_legacy_qspi_wrap.sv:76` |

Parameters: `PARA_APB_ADDR_WIDTH=16`; `PARA_APB_DATA_WIDTH=32`; `PARA_AHB_ADDR_WIDTH=32`; `PARA_AHB_DATA_WIDTH=32`; `PARA_APB_BASE_ADDRESS=32'h0000_0000`; `PARA_AHB_BASE_ADDRESS=32'h0000_0000`; `PARA_APB_ASYNC_FIFO_DEPTH=4`; `PARA_AHB_SYNC_FIFO_DEPTH=8`; `PARA_QSPI_TX_FIFO_DEPTH=32`; `PARA_QSPI_RX_FIFO_DEPTH=32`; `PARA_BUS_CLK_TIMEOUT=5000`; `PARA_MEM_CACHE_COUNT=8`; `PARA_MEM_CACHE_WIDTH=32`; `PARA_PREFETCH_LENGTH=8`.

### 5.2 `m_qspi_ahb_cache`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_ahb` | input | `1` | ahb clock | clock | custom internal signal | Input clock named `i_clk_ahb`. | `m_qspi_ahb_cache.sv:40` |
| `i_rst_n_ahb` | input | `1` | ahb reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_ahb`. | `m_qspi_ahb_cache.sv:40` |
| `i_addr` | input | `[PARA_ADDR_W-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_addr`. | `m_qspi_ahb_cache.sv:40` |
| `o_hit` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_hit`. | `m_qspi_ahb_cache.sv:40` |
| `o_rdata` | output | `[PARA_DATA_W-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_rdata`. | `m_qspi_ahb_cache.sv:40` |
| `i_flush` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_flush`. | `m_qspi_ahb_cache.sv:40` |
| `i_write` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_write`. | `m_qspi_ahb_cache.sv:40` |
| `i_write_en` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_write_en`. | `m_qspi_ahb_cache.sv:40` |
| `i_fill_addr` | input | `[PARA_ADDR_W-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_fill_addr`. | `m_qspi_ahb_cache.sv:40` |
| `i_wdata` | input | `[PARA_DATA_W-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_wdata`. | `m_qspi_ahb_cache.sv:40` |

Parameters: `PARA_ADDR_W=32`; `PARA_DATA_W=32`; `PARA_LINE_COUNT=8`; `LPARA_OFF_W=$clog2(PARA_DATA_W / 32'd8)`; `LPARA_TAG_W=PARA_ADDR_W - $clog2(PARA_DATA_W / 32'd8)`; `LPARA_IDX_W=(PARA_LINE_COUNT > 32'd1) ? $clog2(PARA_LINE_COUNT) : 32'd1`; `LPARA_LAST_IDX=PARA_LINE_COUNT - 32'd1`.

### 5.3 `m_qspi_ahb_if`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_ahb` | input | `1` | ahb clock | clock | custom internal signal | Input clock named `i_clk_ahb`. | `m_qspi_ahb_if.sv:74` |
| `i_rst_n_ahb` | input | `1` | ahb reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_ahb`. | `m_qspi_ahb_if.sv:74` |
| `i_ahb_haddr` | input | `[PARA_AHB_ADDR_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | AHB-like interface | Input data or configuration named `i_ahb_haddr`. | `m_qspi_ahb_if.sv:74` |
| `i_ahb_htrans` | input | `[1:0]` | module-local; see clock/reset inputs | data or configuration | AHB-like interface | Input data or configuration named `i_ahb_htrans`. | `m_qspi_ahb_if.sv:74` |
| `i_ahb_hwdata` | input | `[PARA_AHB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ahb_hwdata`. | `m_qspi_ahb_if.sv:74` |
| `i_ahb_hwrite` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ahb_hwrite`. | `m_qspi_ahb_if.sv:74` |
| `i_ahb_hsel` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ahb_hsel`. | `m_qspi_ahb_if.sv:74` |
| `o_ahb_hrdata` | output | `[PARA_AHB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ahb_hrdata`. | `m_qspi_ahb_if.sv:74` |
| `o_ahb_hreadyout` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_ahb_hreadyout`. | `m_qspi_ahb_if.sv:74` |
| `o_ahb_hresp` | output | `1` | module-local; see clock/reset inputs | data or configuration | AHB-like interface | Output data or configuration named `o_ahb_hresp`. | `m_qspi_ahb_if.sv:74` |
| `i_cfg_fsize` | input | `[4:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cfg_fsize`. | `m_qspi_ahb_if.sv:74` |
| `i_mm_en` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_mm_en`. | `m_qspi_ahb_if.sv:74` |
| `i_cache_flush` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_cache_flush`. | `m_qspi_ahb_if.sv:74` |
| `i_cache_en` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cache_en`. | `m_qspi_ahb_if.sv:74` |
| `o_cache_flush_busy` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_cache_flush_busy`. | `m_qspi_ahb_if.sv:74` |
| `o_cache_en_applied` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cache_en_applied`. | `m_qspi_ahb_if.sv:74` |
| `i_clk_qspi` | input | `1` | qspi clock | clock | custom internal signal | Input clock named `i_clk_qspi`. | `m_qspi_ahb_if.sv:74` |
| `i_rst_n_qspi` | input | `1` | qspi reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_qspi`. | `m_qspi_ahb_if.sv:74` |
| `o_mm_cmd_valid` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_mm_cmd_valid`. | `m_qspi_ahb_if.sv:74` |
| `i_mm_cmd_ready` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_mm_cmd_ready`. | `m_qspi_ahb_if.sv:74` |
| `o_mm_cmd_addr` | output | `[PARA_AHB_ADDR_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_mm_cmd_addr`. | `m_qspi_ahb_if.sv:74` |
| `o_mm_cmd_len` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_mm_cmd_len`. | `m_qspi_ahb_if.sv:74` |
| `o_mm_cmd_write` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_mm_cmd_write`. | `m_qspi_ahb_if.sv:74` |
| `i_mm_rdata_valid` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_mm_rdata_valid`. | `m_qspi_ahb_if.sv:74` |
| `i_mm_rdata` | input | `[PARA_AHB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_mm_rdata`. | `m_qspi_ahb_if.sv:74` |
| `o_mm_rdata_ready` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_mm_rdata_ready`. | `m_qspi_ahb_if.sv:74` |
| `i_mm_rdata_err` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_mm_rdata_err`. | `m_qspi_ahb_if.sv:74` |

Parameters: `PARA_AHB_ADDR_WIDTH=32`; `PARA_AHB_DATA_WIDTH=32`; `PARA_AHB_BASE_ADDRESS=32'h0000_0000`; `PARA_AHB_SYNC_FIFO_DEPTH=8`; `PARA_BUS_CLK_TIMEOUT=5000`; `PARA_MEM_CACHE_COUNT=8`; `PARA_MEM_CACHE_WIDTH=32`; `PARA_PREFETCH_LENGTH=8`; `LPARA_TMO_CNT_W=$clog2(PARA_BUS_CLK_TIMEOUT + 32'd1)`; `LPARA_TMO_LAST=PARA_BUS_CLK_TIMEOUT - 32'd1`; `LPARA_WORD_W=PARA_AHB_ADDR_WIDTH - 32'd2`; `LPARA_WCNT_W=$clog2(PARA_PREFETCH_LENGTH + 32'd1)`; `LPARA_CMD_W=32'd1 + 32'd32 + PARA_AHB_ADDR_WIDTH`; `LPARA_RDATA_W=32'd1 + PARA_AHB_DATA_WIDTH`; `LPARA_PF_BYTES=PARA_PREFETCH_LENGTH * 32'd4`.

### 5.4 `m_qspi_apb_if`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_apb` | input | `1` | apb clock | clock | APB/custom APB bridge | Input clock named `i_clk_apb`. | `m_qspi_apb_if.sv:45` |
| `i_rst_n_apb` | input | `1` | apb reset | active-low reset | APB/custom APB bridge | Input active-low reset named `i_rst_n_apb`. | `m_qspi_apb_if.sv:45` |
| `i_apb_paddr` | input | `[PARA_APB_ADDR_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_apb_paddr`. | `m_qspi_apb_if.sv:45` |
| `i_apb_psel` | input | `1` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_apb_psel`. | `m_qspi_apb_if.sv:45` |
| `i_apb_penable` | input | `1` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_apb_penable`. | `m_qspi_apb_if.sv:45` |
| `i_apb_pwrite` | input | `1` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_apb_pwrite`. | `m_qspi_apb_if.sv:45` |
| `i_apb_pwdata` | input | `[PARA_APB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_apb_pwdata`. | `m_qspi_apb_if.sv:45` |
| `o_apb_pready` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_apb_pready`. | `m_qspi_apb_if.sv:45` |
| `o_apb_prdata` | output | `[PARA_APB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Output data or configuration named `o_apb_prdata`. | `m_qspi_apb_if.sv:45` |
| `o_apb_pslverr` | output | `1` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Output data or configuration named `o_apb_pslverr`. | `m_qspi_apb_if.sv:45` |
| `i_clk_qspi` | input | `1` | qspi clock | clock | custom internal signal | Input clock named `i_clk_qspi`. | `m_qspi_apb_if.sv:45` |
| `i_rst_n_qspi` | input | `1` | qspi reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_qspi`. | `m_qspi_apb_if.sv:45` |
| `o_apb_req_valid` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_apb_req_valid`. | `m_qspi_apb_if.sv:45` |
| `i_apb_req_ready` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_apb_req_ready`. | `m_qspi_apb_if.sv:45` |
| `o_apb_req_write` | output | `1` | module-local; see clock/reset inputs | control/handshake | APB/custom APB bridge | Output control/handshake named `o_apb_req_write`. | `m_qspi_apb_if.sv:45` |
| `o_apb_req_addr` | output | `[PARA_APB_ADDR_WIDTH-1:0]` | module-local; see clock/reset inputs | control/handshake | APB/custom APB bridge | Output control/handshake named `o_apb_req_addr`. | `m_qspi_apb_if.sv:45` |
| `o_apb_req_wdata` | output | `[PARA_APB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | control/handshake | APB/custom APB bridge | Output control/handshake named `o_apb_req_wdata`. | `m_qspi_apb_if.sv:45` |
| `i_apb_rsp_valid` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_apb_rsp_valid`. | `m_qspi_apb_if.sv:45` |
| `o_apb_rsp_ready` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_apb_rsp_ready`. | `m_qspi_apb_if.sv:45` |
| `i_apb_rsp_rdata` | input | `[PARA_APB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_apb_rsp_rdata`. | `m_qspi_apb_if.sv:45` |
| `i_apb_rsp_err` | input | `1` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_apb_rsp_err`. | `m_qspi_apb_if.sv:45` |

Parameters: `PARA_APB_ADDR_WIDTH=16`; `PARA_APB_DATA_WIDTH=32`; `PARA_APB_BASE_ADDRESS=32'h0000_0000`; `PARA_APB_ASYNC_FIFO_DEPTH=4`; `LPARA_APB_FIFO_W=32'd1 + PARA_APB_ADDR_WIDTH + PARA_APB_DATA_WIDTH`; `LPARA_RESP_W=32'd1 + PARA_APB_DATA_WIDTH`.

### 5.5 `m_qspi_async_fifo`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_wr` | input | `1` | wr clock | clock | custom internal signal | Input clock named `i_clk_wr`. | `m_qspi_async_fifo.sv:32` |
| `i_rst_n_wr` | input | `1` | wr reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_wr`. | `m_qspi_async_fifo.sv:32` |
| `i_push` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_push`. | `m_qspi_async_fifo.sv:32` |
| `i_wdata` | input | `[PARA_DATA_W-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_wdata`. | `m_qspi_async_fifo.sv:32` |
| `o_full` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_full`. | `m_qspi_async_fifo.sv:32` |
| `i_clk_rd` | input | `1` | rd clock | clock | custom internal signal | Input clock named `i_clk_rd`. | `m_qspi_async_fifo.sv:32` |
| `i_rst_n_rd` | input | `1` | rd reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_rd`. | `m_qspi_async_fifo.sv:32` |
| `i_pop` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_pop`. | `m_qspi_async_fifo.sv:32` |
| `o_rdata` | output | `[PARA_DATA_W-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_rdata`. | `m_qspi_async_fifo.sv:32` |
| `o_empty` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_empty`. | `m_qspi_async_fifo.sv:32` |

Parameters: `PARA_DATA_W=32`; `PARA_DEPTH=4`; `LPARA_ADDR_W=$clog2(PARA_DEPTH)`; `LPARA_PTR_W=$clog2(PARA_DEPTH) + 1`; `LPARA_FULL_MSK=32'd3 << ($clog2(PARA_DEPTH) - 1)`.

### 5.6 `m_qspi_clk_gen`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk` | input | `1` | i_clk clock | clock | custom internal signal | Input clock named `i_clk`. | `m_qspi_clk_gen.sv:21` |
| `i_rst_n` | input | `1` | i_rst_n reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n`. | `m_qspi_clk_gen.sv:21` |
| `i_en` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_en`. | `m_qspi_clk_gen.sv:21` |
| `i_cpol` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cpol`. | `m_qspi_clk_gen.sv:21` |
| `i_div` | input | `[PARA_DIV_W-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_div`. | `m_qspi_clk_gen.sv:21` |
| `i_run` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_run`. | `m_qspi_clk_gen.sv:21` |
| `i_toggle` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_toggle`. | `m_qspi_clk_gen.sv:21` |
| `i_restart` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_restart`. | `m_qspi_clk_gen.sv:21` |
| `o_spi_sck` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_spi_sck`. | `m_qspi_clk_gen.sv:21` |
| `o_tick` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_tick`. | `m_qspi_clk_gen.sv:21` |
| `o_lead` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_lead`. | `m_qspi_clk_gen.sv:21` |
| `o_trail` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_trail`. | `m_qspi_clk_gen.sv:21` |

Parameters: `PARA_DIV_W=16`.

### 5.7 `m_qspi_clk_mgr`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_qspi` | input | `1` | qspi clock | clock | custom internal signal | Input clock named `i_clk_qspi`. | `m_qspi_clk_mgr.sv:48` |
| `i_rst_n_qspi` | input | `1` | qspi reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_qspi`. | `m_qspi_clk_mgr.sv:48` |
| `i_clk_cfg_valid` | input | `1` | cfg_valid clock | clock | valid/ready handshake | Input clock named `i_clk_cfg_valid`. | `m_qspi_clk_mgr.sv:48` |
| `o_clk_cfg_ready` | output | `1` | o_clk_cfg_ready clock | clock | valid/ready handshake | Output clock named `o_clk_cfg_ready`. | `m_qspi_clk_mgr.sv:48` |
| `i_clk_prescaler` | input | `[7:0]` | prescaler clock | clock | custom internal signal | Input clock named `i_clk_prescaler`. | `m_qspi_clk_mgr.sv:48` |
| `i_clk_ckmode` | input | `1` | ckmode clock | clock | custom internal signal | Input clock named `i_clk_ckmode`. | `m_qspi_clk_mgr.sv:48` |
| `i_clk_css` | input | `[7:0]` | css clock | clock | custom internal signal | Input clock named `i_clk_css`. | `m_qspi_clk_mgr.sv:48` |
| `i_clk_csh` | input | `[7:0]` | csh clock | clock | custom internal signal | Input clock named `i_clk_csh`. | `m_qspi_clk_mgr.sv:48` |
| `i_clk_csidle` | input | `[7:0]` | csidle clock | clock | custom internal signal | Input clock named `i_clk_csidle`. | `m_qspi_clk_mgr.sv:48` |
| `i_csn_frame` | input | `1` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Input data or configuration named `i_csn_frame`. | `m_qspi_clk_mgr.sv:48` |
| `i_csn_pad` | input | `1` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Input data or configuration named `i_csn_pad`. | `m_qspi_clk_mgr.sv:48` |
| `o_csn_hold` | output | `1` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Output data or configuration named `o_csn_hold`. | `m_qspi_clk_mgr.sv:48` |
| `o_csn_idle` | output | `1` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Output data or configuration named `o_csn_idle`. | `m_qspi_clk_mgr.sv:48` |
| `i_clk_ph_valid` | input | `1` | ph_valid clock | clock | valid/ready handshake | Input clock named `i_clk_ph_valid`. | `m_qspi_clk_mgr.sv:48` |
| `o_clk_ph_ready` | output | `1` | o_clk_ph_ready clock | clock | valid/ready handshake | Output clock named `o_clk_ph_ready`. | `m_qspi_clk_mgr.sv:48` |
| `i_clk_ph_ddr` | input | `1` | ph_ddr clock | clock | custom internal signal | Input clock named `i_clk_ph_ddr`. | `m_qspi_clk_mgr.sv:48` |
| `i_clk_ph_end` | input | `1` | ph_end clock | clock | custom internal signal | Input clock named `i_clk_ph_end`. | `m_qspi_clk_mgr.sv:48` |
| `i_clk_ph_next_valid` | input | `1` | ph_next_valid clock | clock | valid/ready handshake | Input clock named `i_clk_ph_next_valid`. | `m_qspi_clk_mgr.sv:48` |
| `i_clk_ph_next_ddr` | input | `1` | ph_next_ddr clock | clock | custom internal signal | Input clock named `i_clk_ph_next_ddr`. | `m_qspi_clk_mgr.sv:48` |
| `i_clk_ph_advance` | input | `1` | ph_advance clock | clock | custom internal signal | Input clock named `i_clk_ph_advance`. | `m_qspi_clk_mgr.sv:48` |
| `i_sclk_en` | input | `1` | i_sclk_en clock | clock | QSPI serial pins/control | Input clock named `i_sclk_en`. | `m_qspi_clk_mgr.sv:48` |
| `i_sclk_pause` | input | `1` | i_sclk_pause clock | clock | QSPI serial pins/control | Input clock named `i_sclk_pause`. | `m_qspi_clk_mgr.sv:48` |
| `o_launch` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_launch`. | `m_qspi_clk_mgr.sv:48` |
| `o_sample` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_sample`. | `m_qspi_clk_mgr.sv:48` |
| `o_sclk` | output | `1` | o_sclk clock | clock | QSPI serial pins/control | Output clock named `o_sclk`. | `m_qspi_clk_mgr.sv:48` |

Parameters: `LPARA_PRESCALER_W=8`; `LPARA_DLY_W=8`.

### 5.8 `m_qspi_cmd_seq`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_qspi` | input | `1` | qspi clock | clock | custom internal signal | Input clock named `i_clk_qspi`. | `m_qspi_cmd_seq.sv:54` |
| `i_rst_n_qspi` | input | `1` | qspi reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_qspi`. | `m_qspi_cmd_seq.sv:54` |
| `i_cfg_fmode` | input | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cfg_fmode`. | `m_qspi_cmd_seq.sv:54` |
| `i_cfg_imode` | input | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cfg_imode`. | `m_qspi_cmd_seq.sv:54` |
| `i_cfg_instruction` | input | `[7:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cfg_instruction`. | `m_qspi_cmd_seq.sv:54` |
| `i_cfg_admode` | input | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cfg_admode`. | `m_qspi_cmd_seq.sv:54` |
| `i_cfg_adsize` | input | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cfg_adsize`. | `m_qspi_cmd_seq.sv:54` |
| `i_cfg_abmode` | input | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cfg_abmode`. | `m_qspi_cmd_seq.sv:54` |
| `i_cfg_absize` | input | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cfg_absize`. | `m_qspi_cmd_seq.sv:54` |
| `i_cfg_alternate` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cfg_alternate`. | `m_qspi_cmd_seq.sv:54` |
| `i_cfg_dcyc` | input | `[4:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cfg_dcyc`. | `m_qspi_cmd_seq.sv:54` |
| `i_cfg_dmode` | input | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cfg_dmode`. | `m_qspi_cmd_seq.sv:54` |
| `i_cfg_ddrm` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cfg_ddrm`. | `m_qspi_cmd_seq.sv:54` |
| `i_cfg_sioo` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cfg_sioo`. | `m_qspi_cmd_seq.sv:54` |
| `i_cfg_fsize` | input | `[4:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cfg_fsize`. | `m_qspi_cmd_seq.sv:54` |
| `i_cfg_ccr_wr` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cfg_ccr_wr`. | `m_qspi_cmd_seq.sv:54` |
| `i_en` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_en`. | `m_qspi_cmd_seq.sv:54` |
| `i_abort` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_abort`. | `m_qspi_cmd_seq.sv:54` |
| `i_ind_rd_valid` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_ind_rd_valid`. | `m_qspi_cmd_seq.sv:54` |
| `o_ind_rd_ready` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_ind_rd_ready`. | `m_qspi_cmd_seq.sv:54` |
| `i_ind_wr_valid` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_ind_wr_valid`. | `m_qspi_cmd_seq.sv:54` |
| `o_ind_wr_ready` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_ind_wr_ready`. | `m_qspi_cmd_seq.sv:54` |
| `i_ind_addr` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ind_addr`. | `m_qspi_cmd_seq.sv:54` |
| `i_ind_len` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ind_len`. | `m_qspi_cmd_seq.sv:54` |
| `i_poll_trig_valid` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_poll_trig_valid`. | `m_qspi_cmd_seq.sv:54` |
| `o_poll_trig_ready` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_poll_trig_ready`. | `m_qspi_cmd_seq.sv:54` |
| `i_mm_trig_valid` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_mm_trig_valid`. | `m_qspi_cmd_seq.sv:54` |
| `o_mm_trig_ready` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_mm_trig_ready`. | `m_qspi_cmd_seq.sv:54` |
| `i_mm_trig_addr` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_mm_trig_addr`. | `m_qspi_cmd_seq.sv:54` |
| `i_mm_trig_len` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_mm_trig_len`. | `m_qspi_cmd_seq.sv:54` |
| `o_cs_busy` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_cs_busy`. | `m_qspi_cmd_seq.sv:54` |
| `o_cs_xfer_done` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_cs_xfer_done`. | `m_qspi_cmd_seq.sv:54` |
| `o_cs_abort_done` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_cs_abort_done`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_valid` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_ph_valid`. | `m_qspi_cmd_seq.sv:54` |
| `i_ph_ready` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_ph_ready`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_direction` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ph_direction`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_source` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ph_source`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_length` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ph_length`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_mode` | output | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ph_mode`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_rate` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ph_rate`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_immediate` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ph_immediate`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_dummy` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ph_dummy`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_dummy_cycle` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ph_dummy_cycle`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_next_valid` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_ph_next_valid`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_next_direction` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ph_next_direction`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_next_source` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ph_next_source`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_next_length` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ph_next_length`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_next_mode` | output | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ph_next_mode`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_next_rate` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ph_next_rate`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_next_immediate` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ph_next_immediate`. | `m_qspi_cmd_seq.sv:54` |
| `o_ph_next_dummy_cycle` | output | `[4:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ph_next_dummy_cycle`. | `m_qspi_cmd_seq.sv:54` |
| `i_ph_done` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_ph_done`. | `m_qspi_cmd_seq.sv:54` |
| `o_csn_frame` | output | `1` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Output data or configuration named `o_csn_frame`. | `m_qspi_cmd_seq.sv:54` |
| `o_csn_rise` | output | `1` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Output data or configuration named `o_csn_rise`. | `m_qspi_cmd_seq.sv:54` |
| `i_csn_hold` | input | `1` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Input data or configuration named `i_csn_hold`. | `m_qspi_cmd_seq.sv:54` |
| `i_csn_idle` | input | `1` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Input data or configuration named `i_csn_idle`. | `m_qspi_cmd_seq.sv:54` |
| `o_clk_ph_valid` | output | `1` | o_clk_ph_valid clock | clock | valid/ready handshake | Output clock named `o_clk_ph_valid`. | `m_qspi_cmd_seq.sv:54` |
| `i_clk_ph_ready` | input | `1` | ph_ready clock | clock | valid/ready handshake | Input clock named `i_clk_ph_ready`. | `m_qspi_cmd_seq.sv:54` |
| `o_clk_ph_ddr` | output | `1` | o_clk_ph_ddr clock | clock | custom internal signal | Output clock named `o_clk_ph_ddr`. | `m_qspi_cmd_seq.sv:54` |
| `o_clk_ph_end` | output | `1` | o_clk_ph_end clock | clock | custom internal signal | Output clock named `o_clk_ph_end`. | `m_qspi_cmd_seq.sv:54` |
| `o_csn` | output | `1` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Output data or configuration named `o_csn`. | `m_qspi_cmd_seq.sv:54` |

Parameters: none..

### 5.9 `m_qspi_dma_if`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_dma` | input | `1` | dma clock | clock | DMA request/clear handshake | Input clock named `i_clk_dma`. | `m_qspi_dma_if.sv:24` |
| `i_rst_n_dma` | input | `1` | dma reset | active-low reset | DMA request/clear handshake | Input active-low reset named `i_rst_n_dma`. | `m_qspi_dma_if.sv:24` |
| `o_dma_tx_req` | output | `1` | module-local; see clock/reset inputs | control/handshake | DMA request/clear handshake | Output control/handshake named `o_dma_tx_req`. | `m_qspi_dma_if.sv:24` |
| `i_dma_tx_clr` | input | `1` | module-local; see clock/reset inputs | control/handshake | DMA request/clear handshake | Input control/handshake named `i_dma_tx_clr`. | `m_qspi_dma_if.sv:24` |
| `o_dma_rx_req` | output | `1` | module-local; see clock/reset inputs | control/handshake | DMA request/clear handshake | Output control/handshake named `o_dma_rx_req`. | `m_qspi_dma_if.sv:24` |
| `i_dma_rx_clr` | input | `1` | module-local; see clock/reset inputs | control/handshake | DMA request/clear handshake | Input control/handshake named `i_dma_rx_clr`. | `m_qspi_dma_if.sv:24` |
| `i_clk_qspi` | input | `1` | qspi clock | clock | custom internal signal | Input clock named `i_clk_qspi`. | `m_qspi_dma_if.sv:24` |
| `i_rst_n_qspi` | input | `1` | qspi reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_qspi`. | `m_qspi_dma_if.sv:24` |
| `i_dma_tx_cond` | input | `1` | module-local; see clock/reset inputs | data or configuration | DMA request/clear handshake | Input data or configuration named `i_dma_tx_cond`. | `m_qspi_dma_if.sv:24` |
| `i_dma_rx_cond` | input | `1` | module-local; see clock/reset inputs | data or configuration | DMA request/clear handshake | Input data or configuration named `i_dma_rx_cond`. | `m_qspi_dma_if.sv:24` |
| `o_dma_tx_clr` | output | `1` | module-local; see clock/reset inputs | control/handshake | DMA request/clear handshake | Output control/handshake named `o_dma_tx_clr`. | `m_qspi_dma_if.sv:24` |
| `o_dma_rx_clr` | output | `1` | module-local; see clock/reset inputs | control/handshake | DMA request/clear handshake | Output control/handshake named `o_dma_rx_clr`. | `m_qspi_dma_if.sv:24` |
| `i_abort` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_abort`. | `m_qspi_dma_if.sv:24` |

Parameters: none..

### 5.10 `m_qspi_edge_sel`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk` | input | `1` | i_clk clock | clock | custom internal signal | Input clock named `i_clk`. | `m_qspi_edge_sel.sv:21` |
| `i_rst_n` | input | `1` | i_rst_n reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n`. | `m_qspi_edge_sel.sv:21` |
| `i_en` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_en`. | `m_qspi_edge_sel.sv:21` |
| `i_mstr` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_mstr`. | `m_qspi_edge_sel.sv:21` |
| `i_cpol` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cpol`. | `m_qspi_edge_sel.sv:21` |
| `i_cpha` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cpha`. | `m_qspi_edge_sel.sv:21` |
| `i_master_lead` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_master_lead`. | `m_qspi_edge_sel.sv:21` |
| `i_master_trail` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_master_trail`. | `m_qspi_edge_sel.sv:21` |
| `i_sck_sync` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_sck_sync`. | `m_qspi_edge_sel.sv:21` |
| `i_ss_sync_n` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ss_sync_n`. | `m_qspi_edge_sel.sv:21` |
| `i_rate` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_rate`. | `m_qspi_edge_sel.sv:21` |
| `o_sample` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_sample`. | `m_qspi_edge_sel.sv:21` |
| `o_shift` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_shift`. | `m_qspi_edge_sel.sv:21` |
| `o_edge` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_edge`. | `m_qspi_edge_sel.sv:21` |
| `o_ss_fall` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ss_fall`. | `m_qspi_edge_sel.sv:21` |
| `o_ss_rise` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ss_rise`. | `m_qspi_edge_sel.sv:21` |

Parameters: none..

### 5.11 `m_qspi_fifo`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_qspi` | input | `1` | qspi clock | clock | custom internal signal | Input clock named `i_clk_qspi`. | `m_qspi_fifo.sv:29` |
| `i_rst_n_qspi` | input | `1` | qspi reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_qspi`. | `m_qspi_fifo.sv:29` |
| `i_abort` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_abort`. | `m_qspi_fifo.sv:29` |
| `i_mm_en` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_mm_en`. | `m_qspi_fifo.sv:29` |
| `i_tx_push` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_tx_push`. | `m_qspi_fifo.sv:29` |
| `i_tx_wdata` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_tx_wdata`. | `m_qspi_fifo.sv:29` |
| `o_tx_full` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_tx_full`. | `m_qspi_fifo.sv:29` |
| `o_tx_level` | output | `[LPARA_TX_LVL_W-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_tx_level`. | `m_qspi_fifo.sv:29` |
| `i_tx_pop` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_tx_pop`. | `m_qspi_fifo.sv:29` |
| `o_tx_rdata` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_tx_rdata`. | `m_qspi_fifo.sv:29` |
| `o_tx_empty` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_tx_empty`. | `m_qspi_fifo.sv:29` |
| `i_rx_push` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_rx_push`. | `m_qspi_fifo.sv:29` |
| `i_rx_wdata` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_rx_wdata`. | `m_qspi_fifo.sv:29` |
| `o_rx_full` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_rx_full`. | `m_qspi_fifo.sv:29` |
| `i_rx_pop` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_rx_pop`. | `m_qspi_fifo.sv:29` |
| `o_rx_rdata` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_rx_rdata`. | `m_qspi_fifo.sv:29` |
| `o_rx_empty` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_rx_empty`. | `m_qspi_fifo.sv:29` |
| `o_rx_level` | output | `[LPARA_RX_LVL_W-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_rx_level`. | `m_qspi_fifo.sv:29` |
| `i_mm_rx_pop` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_mm_rx_pop`. | `m_qspi_fifo.sv:29` |
| `o_mm_rx_rdata` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_mm_rx_rdata`. | `m_qspi_fifo.sv:29` |
| `o_mm_rx_empty` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_mm_rx_empty`. | `m_qspi_fifo.sv:29` |

Parameters: `PARA_QSPI_TX_FIFO_DEPTH=32`; `PARA_QSPI_RX_FIFO_DEPTH=32`; `LPARA_TX_LVL_W=$clog2(PARA_QSPI_TX_FIFO_DEPTH) + 1`; `LPARA_RX_LVL_W=$clog2(PARA_QSPI_RX_FIFO_DEPTH) + 1`.

### 5.12 `m_qspi_int_gen`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_qspi` | input | `1` | qspi clock | clock | custom internal signal | Input clock named `i_clk_qspi`. | `m_qspi_int_gen.sv:16` |
| `i_rst_n_qspi` | input | `1` | qspi reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_qspi`. | `m_qspi_int_gen.sv:16` |
| `i_int_flags` | input | `[7:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_int_flags`. | `m_qspi_int_gen.sv:16` |
| `i_int_en` | input | `[7:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_int_en`. | `m_qspi_int_gen.sv:16` |
| `o_int_irq` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_int_irq`. | `m_qspi_int_gen.sv:16` |

Parameters: none..

### 5.13 `m_qspi_mm_ctrl`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_qspi` | input | `1` | qspi clock | clock | custom internal signal | Input clock named `i_clk_qspi`. | `m_qspi_mm_ctrl.sv:32` |
| `i_rst_n_qspi` | input | `1` | qspi reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_qspi`. | `m_qspi_mm_ctrl.sv:32` |
| `i_mm_en` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_mm_en`. | `m_qspi_mm_ctrl.sv:32` |
| `i_abort` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_abort`. | `m_qspi_mm_ctrl.sv:32` |
| `i_prescaler_err` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_prescaler_err`. | `m_qspi_mm_ctrl.sv:32` |
| `o_mm_tef_set` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_mm_tef_set`. | `m_qspi_mm_ctrl.sv:32` |
| `i_cs_busy` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_cs_busy`. | `m_qspi_mm_ctrl.sv:32` |
| `i_mm_cmd_valid` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_mm_cmd_valid`. | `m_qspi_mm_ctrl.sv:32` |
| `o_mm_cmd_ready` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_mm_cmd_ready`. | `m_qspi_mm_ctrl.sv:32` |
| `i_mm_cmd_addr` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_mm_cmd_addr`. | `m_qspi_mm_ctrl.sv:32` |
| `i_mm_cmd_len` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_mm_cmd_len`. | `m_qspi_mm_ctrl.sv:32` |
| `i_mm_cmd_write` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_mm_cmd_write`. | `m_qspi_mm_ctrl.sv:32` |
| `o_mm_rdata_valid` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_mm_rdata_valid`. | `m_qspi_mm_ctrl.sv:32` |
| `i_mm_rdata_ready` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_mm_rdata_ready`. | `m_qspi_mm_ctrl.sv:32` |
| `o_mm_rdata` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_mm_rdata`. | `m_qspi_mm_ctrl.sv:32` |
| `o_mm_rdata_err` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_mm_rdata_err`. | `m_qspi_mm_ctrl.sv:32` |
| `o_mm_trig_valid` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_mm_trig_valid`. | `m_qspi_mm_ctrl.sv:32` |
| `i_mm_trig_ready` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_mm_trig_ready`. | `m_qspi_mm_ctrl.sv:32` |
| `o_mm_trig_addr` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_mm_trig_addr`. | `m_qspi_mm_ctrl.sv:32` |
| `o_mm_trig_len` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_mm_trig_len`. | `m_qspi_mm_ctrl.sv:32` |
| `o_mm_rx_pop` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_mm_rx_pop`. | `m_qspi_mm_ctrl.sv:32` |
| `o_mm_rx_owner` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_mm_rx_owner`. | `m_qspi_mm_ctrl.sv:32` |
| `i_mm_rx_rdata` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_mm_rx_rdata`. | `m_qspi_mm_ctrl.sv:32` |
| `i_mm_rx_empty` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_mm_rx_empty`. | `m_qspi_mm_ctrl.sv:32` |

Parameters: `PARA_PREFETCH_LENGTH=8`; `LPARA_WCNT_W=$clog2(PARA_PREFETCH_LENGTH + 32'd1)`.

### 5.14 `m_qspi_poll_ctrl`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_qspi` | input | `1` | qspi clock | clock | custom internal signal | Input clock named `i_clk_qspi`. | `m_qspi_poll_ctrl.sv:30` |
| `i_rst_n_qspi` | input | `1` | qspi reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_qspi`. | `m_qspi_poll_ctrl.sv:30` |
| `i_poll_len` | input | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_poll_len`. | `m_qspi_poll_ctrl.sv:30` |
| `i_poll_match` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_poll_match`. | `m_qspi_poll_ctrl.sv:30` |
| `i_poll_mask` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_poll_mask`. | `m_qspi_poll_ctrl.sv:30` |
| `i_poll_interval` | input | `[15:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_poll_interval`. | `m_qspi_poll_ctrl.sv:30` |
| `i_poll_timeout` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_poll_timeout`. | `m_qspi_poll_ctrl.sv:30` |
| `i_poll_pmm` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_poll_pmm`. | `m_qspi_poll_ctrl.sv:30` |
| `i_poll_ena` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_poll_ena`. | `m_qspi_poll_ctrl.sv:30` |
| `i_poll_apms` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_poll_apms`. | `m_qspi_poll_ctrl.sv:30` |
| `i_poll_ptcen` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_poll_ptcen`. | `m_qspi_poll_ctrl.sv:30` |
| `i_poll_start_valid` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_poll_start_valid`. | `m_qspi_poll_ctrl.sv:30` |
| `o_poll_start_ready` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_poll_start_ready`. | `m_qspi_poll_ctrl.sv:30` |
| `i_abort` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_abort`. | `m_qspi_poll_ctrl.sv:30` |
| `i_csn_frame` | input | `1` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Input data or configuration named `i_csn_frame`. | `m_qspi_poll_ctrl.sv:30` |
| `i_cs_busy` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_cs_busy`. | `m_qspi_poll_ctrl.sv:30` |
| `o_poll_status` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_poll_status`. | `m_qspi_poll_ctrl.sv:30` |
| `o_poll_smf_set` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_poll_smf_set`. | `m_qspi_poll_ctrl.sv:30` |
| `o_poll_stof_set` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_poll_stof_set`. | `m_qspi_poll_ctrl.sv:30` |
| `o_poll_stopped` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_poll_stopped`. | `m_qspi_poll_ctrl.sv:30` |
| `o_poll_trig_valid` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_poll_trig_valid`. | `m_qspi_poll_ctrl.sv:30` |
| `i_poll_trig_ready` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_poll_trig_ready`. | `m_qspi_poll_ctrl.sv:30` |
| `i_st_valid` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_st_valid`. | `m_qspi_poll_ctrl.sv:30` |
| `o_st_ready` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_st_ready`. | `m_qspi_poll_ctrl.sv:30` |
| `i_st_data` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_st_data`. | `m_qspi_poll_ctrl.sv:30` |

Parameters: none..

### 5.15 `m_qspi_pulse_sync`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_src` | input | `1` | src clock | clock | custom internal signal | Input clock named `i_clk_src`. | `m_qspi_pulse_sync.sv:21` |
| `i_rst_n_src` | input | `1` | src reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_src`. | `m_qspi_pulse_sync.sv:21` |
| `i_pulse` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_pulse`. | `m_qspi_pulse_sync.sv:21` |
| `o_src_busy` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_src_busy`. | `m_qspi_pulse_sync.sv:21` |
| `i_clk_dst` | input | `1` | dst clock | clock | custom internal signal | Input clock named `i_clk_dst`. | `m_qspi_pulse_sync.sv:21` |
| `i_rst_n_dst` | input | `1` | dst reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_dst`. | `m_qspi_pulse_sync.sv:21` |
| `o_pulse` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_pulse`. | `m_qspi_pulse_sync.sv:21` |

Parameters: none..

### 5.16 `m_qspi_reg_cfg`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_qspi` | input | `1` | qspi clock | clock | custom internal signal | Input clock named `i_clk_qspi`. | `m_qspi_reg_cfg.sv:61` |
| `i_rst_n_qspi` | input | `1` | qspi reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_qspi`. | `m_qspi_reg_cfg.sv:61` |
| `i_apb_req_valid` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_apb_req_valid`. | `m_qspi_reg_cfg.sv:61` |
| `o_apb_req_ready` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_apb_req_ready`. | `m_qspi_reg_cfg.sv:61` |
| `i_apb_req_write` | input | `1` | module-local; see clock/reset inputs | control/handshake | APB/custom APB bridge | Input control/handshake named `i_apb_req_write`. | `m_qspi_reg_cfg.sv:61` |
| `i_apb_req_addr` | input | `[PARA_APB_ADDR_WIDTH-1:0]` | module-local; see clock/reset inputs | control/handshake | APB/custom APB bridge | Input control/handshake named `i_apb_req_addr`. | `m_qspi_reg_cfg.sv:61` |
| `i_apb_req_wdata` | input | `[PARA_APB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | control/handshake | APB/custom APB bridge | Input control/handshake named `i_apb_req_wdata`. | `m_qspi_reg_cfg.sv:61` |
| `o_apb_rsp_valid` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_apb_rsp_valid`. | `m_qspi_reg_cfg.sv:61` |
| `i_apb_rsp_ready` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_apb_rsp_ready`. | `m_qspi_reg_cfg.sv:61` |
| `o_apb_rsp_rdata` | output | `[PARA_APB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Output data or configuration named `o_apb_rsp_rdata`. | `m_qspi_reg_cfg.sv:61` |
| `o_apb_rsp_err` | output | `1` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Output data or configuration named `o_apb_rsp_err`. | `m_qspi_reg_cfg.sv:61` |
| `o_en` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_en`. | `m_qspi_reg_cfg.sv:61` |
| `o_abort` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_abort`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_fmode` | output | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_fmode`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_imode` | output | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_imode`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_instruction` | output | `[7:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_instruction`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_admode` | output | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_admode`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_adsize` | output | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_adsize`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_abmode` | output | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_abmode`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_absize` | output | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_absize`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_alternate` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_alternate`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_dcyc` | output | `[4:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_dcyc`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_dmode` | output | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_dmode`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_ddrm` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_ddrm`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_sioo` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_sioo`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_fsize` | output | `[4:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_fsize`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_css` | output | `[7:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_css`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_csh` | output | `[7:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_csh`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_csidle` | output | `[7:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_csidle`. | `m_qspi_reg_cfg.sv:61` |
| `o_cfg_ccr_wr` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cfg_ccr_wr`. | `m_qspi_reg_cfg.sv:61` |
| `o_ind_rd_valid` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_ind_rd_valid`. | `m_qspi_reg_cfg.sv:61` |
| `i_ind_rd_ready` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_ind_rd_ready`. | `m_qspi_reg_cfg.sv:61` |
| `o_ind_wr_valid` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_ind_wr_valid`. | `m_qspi_reg_cfg.sv:61` |
| `i_ind_wr_ready` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_ind_wr_ready`. | `m_qspi_reg_cfg.sv:61` |
| `o_ind_addr` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ind_addr`. | `m_qspi_reg_cfg.sv:61` |
| `o_ind_len` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ind_len`. | `m_qspi_reg_cfg.sv:61` |
| `i_cs_busy` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_cs_busy`. | `m_qspi_reg_cfg.sv:61` |
| `i_cs_xfer_done` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_cs_xfer_done`. | `m_qspi_reg_cfg.sv:61` |
| `i_cs_abort_done` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_cs_abort_done`. | `m_qspi_reg_cfg.sv:61` |
| `o_clk_prescaler` | output | `[7:0]` | o_clk_prescaler clock | clock | custom internal signal | Output clock named `o_clk_prescaler`. | `m_qspi_reg_cfg.sv:61` |
| `o_clk_ckmode` | output | `1` | o_clk_ckmode clock | clock | custom internal signal | Output clock named `o_clk_ckmode`. | `m_qspi_reg_cfg.sv:61` |
| `o_clk_cfg_valid` | output | `1` | o_clk_cfg_valid clock | clock | valid/ready handshake | Output clock named `o_clk_cfg_valid`. | `m_qspi_reg_cfg.sv:61` |
| `i_clk_cfg_ready` | input | `1` | cfg_ready clock | clock | valid/ready handshake | Input clock named `i_clk_cfg_ready`. | `m_qspi_reg_cfg.sv:61` |
| `o_poll_len` | output | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_poll_len`. | `m_qspi_reg_cfg.sv:61` |
| `o_poll_match` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_poll_match`. | `m_qspi_reg_cfg.sv:61` |
| `o_poll_mask` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_poll_mask`. | `m_qspi_reg_cfg.sv:61` |
| `o_poll_interval` | output | `[15:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_poll_interval`. | `m_qspi_reg_cfg.sv:61` |
| `o_poll_timeout` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_poll_timeout`. | `m_qspi_reg_cfg.sv:61` |
| `o_poll_pmm` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_poll_pmm`. | `m_qspi_reg_cfg.sv:61` |
| `o_poll_apms` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_poll_apms`. | `m_qspi_reg_cfg.sv:61` |
| `o_poll_ptcen` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_poll_ptcen`. | `m_qspi_reg_cfg.sv:61` |
| `o_poll_ena` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_poll_ena`. | `m_qspi_reg_cfg.sv:61` |
| `o_poll_start_valid` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_poll_start_valid`. | `m_qspi_reg_cfg.sv:61` |
| `i_poll_start_ready` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_poll_start_ready`. | `m_qspi_reg_cfg.sv:61` |
| `i_poll_status` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_poll_status`. | `m_qspi_reg_cfg.sv:61` |
| `i_poll_smf_set` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_poll_smf_set`. | `m_qspi_reg_cfg.sv:61` |
| `i_poll_stof_set` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_poll_stof_set`. | `m_qspi_reg_cfg.sv:61` |
| `i_poll_stopped` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_poll_stopped`. | `m_qspi_reg_cfg.sv:61` |
| `o_tx_push` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_tx_push`. | `m_qspi_reg_cfg.sv:61` |
| `o_tx_wdata` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_tx_wdata`. | `m_qspi_reg_cfg.sv:61` |
| `i_tx_full` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_tx_full`. | `m_qspi_reg_cfg.sv:61` |
| `i_tx_level` | input | `[LPARA_TX_LVL_W-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_tx_level`. | `m_qspi_reg_cfg.sv:61` |
| `o_rx_pop` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_rx_pop`. | `m_qspi_reg_cfg.sv:61` |
| `i_rx_rdata` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_rx_rdata`. | `m_qspi_reg_cfg.sv:61` |
| `i_rx_empty` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_rx_empty`. | `m_qspi_reg_cfg.sv:61` |
| `i_rx_level` | input | `[LPARA_RX_LVL_W-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_rx_level`. | `m_qspi_reg_cfg.sv:61` |
| `o_int_flags` | output | `[7:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_int_flags`. | `m_qspi_reg_cfg.sv:61` |
| `o_int_en` | output | `[7:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_int_en`. | `m_qspi_reg_cfg.sv:61` |
| `o_dma_tx_cond` | output | `1` | module-local; see clock/reset inputs | data or configuration | DMA request/clear handshake | Output data or configuration named `o_dma_tx_cond`. | `m_qspi_reg_cfg.sv:61` |
| `o_dma_rx_cond` | output | `1` | module-local; see clock/reset inputs | data or configuration | DMA request/clear handshake | Output data or configuration named `o_dma_rx_cond`. | `m_qspi_reg_cfg.sv:61` |
| `i_dma_tx_clr` | input | `1` | module-local; see clock/reset inputs | control/handshake | DMA request/clear handshake | Input control/handshake named `i_dma_tx_clr`. | `m_qspi_reg_cfg.sv:61` |
| `i_dma_rx_clr` | input | `1` | module-local; see clock/reset inputs | control/handshake | DMA request/clear handshake | Input control/handshake named `i_dma_rx_clr`. | `m_qspi_reg_cfg.sv:61` |
| `o_mm_en` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_mm_en`. | `m_qspi_reg_cfg.sv:61` |
| `o_prescaler_err` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_prescaler_err`. | `m_qspi_reg_cfg.sv:61` |
| `i_mm_tef_set` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_mm_tef_set`. | `m_qspi_reg_cfg.sv:61` |
| `i_cache_flush_busy` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_cache_flush_busy`. | `m_qspi_reg_cfg.sv:61` |
| `i_cache_en_applied` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_cache_en_applied`. | `m_qspi_reg_cfg.sv:61` |
| `o_cache_flush` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_cache_flush`. | `m_qspi_reg_cfg.sv:61` |
| `o_cache_en` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_cache_en`. | `m_qspi_reg_cfg.sv:61` |

Parameters: `PARA_APB_ADDR_WIDTH=16`; `PARA_APB_DATA_WIDTH=32`; `PARA_QSPI_TX_FIFO_DEPTH=32`; `PARA_QSPI_RX_FIFO_DEPTH=32`; `LPARA_TX_LVL_W=$clog2(PARA_QSPI_TX_FIFO_DEPTH) + 1`; `LPARA_RX_LVL_W=$clog2(PARA_QSPI_RX_FIFO_DEPTH) + 1`.

### 5.17 `m_qspi_shifter`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_qspi` | input | `1` | qspi clock | clock | custom internal signal | Input clock named `i_clk_qspi`. | `m_qspi_shifter.sv:40` |
| `i_rst_n_qspi` | input | `1` | qspi reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_qspi`. | `m_qspi_shifter.sv:40` |
| `i_fsize` | input | `[4:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_fsize`. | `m_qspi_shifter.sv:40` |
| `i_ph_valid` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_ph_valid`. | `m_qspi_shifter.sv:40` |
| `o_ph_ready` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_ph_ready`. | `m_qspi_shifter.sv:40` |
| `i_ph_direction` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ph_direction`. | `m_qspi_shifter.sv:40` |
| `i_ph_source` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ph_source`. | `m_qspi_shifter.sv:40` |
| `i_ph_length` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ph_length`. | `m_qspi_shifter.sv:40` |
| `i_ph_mode` | input | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ph_mode`. | `m_qspi_shifter.sv:40` |
| `i_ph_rate` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ph_rate`. | `m_qspi_shifter.sv:40` |
| `i_ph_immediate` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ph_immediate`. | `m_qspi_shifter.sv:40` |
| `i_ph_dummy_cycle` | input | `[4:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ph_dummy_cycle`. | `m_qspi_shifter.sv:40` |
| `i_ph_next_valid` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_ph_next_valid`. | `m_qspi_shifter.sv:40` |
| `i_ph_next_direction` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ph_next_direction`. | `m_qspi_shifter.sv:40` |
| `i_ph_next_source` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ph_next_source`. | `m_qspi_shifter.sv:40` |
| `i_ph_next_length` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ph_next_length`. | `m_qspi_shifter.sv:40` |
| `i_ph_next_mode` | input | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ph_next_mode`. | `m_qspi_shifter.sv:40` |
| `i_ph_next_rate` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ph_next_rate`. | `m_qspi_shifter.sv:40` |
| `i_ph_next_immediate` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ph_next_immediate`. | `m_qspi_shifter.sv:40` |
| `i_ph_next_dummy_cycle` | input | `[4:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ph_next_dummy_cycle`. | `m_qspi_shifter.sv:40` |
| `o_ph_done` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_ph_done`. | `m_qspi_shifter.sv:40` |
| `i_csn_frame` | input | `1` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Input data or configuration named `i_csn_frame`. | `m_qspi_shifter.sv:40` |
| `i_abort` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_abort`. | `m_qspi_shifter.sv:40` |
| `i_clk_ph_ready` | input | `1` | ph_ready clock | clock | valid/ready handshake | Input clock named `i_clk_ph_ready`. | `m_qspi_shifter.sv:40` |
| `o_sclk_en` | output | `1` | o_sclk_en clock | clock | QSPI serial pins/control | Output clock named `o_sclk_en`. | `m_qspi_shifter.sv:40` |
| `o_sclk_pause` | output | `1` | o_sclk_pause clock | clock | QSPI serial pins/control | Output clock named `o_sclk_pause`. | `m_qspi_shifter.sv:40` |
| `i_launch` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_launch`. | `m_qspi_shifter.sv:40` |
| `i_sample` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_sample`. | `m_qspi_shifter.sv:40` |
| `o_tx_pop` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_tx_pop`. | `m_qspi_shifter.sv:40` |
| `i_tx_rdata` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_tx_rdata`. | `m_qspi_shifter.sv:40` |
| `i_tx_empty` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_tx_empty`. | `m_qspi_shifter.sv:40` |
| `o_rx_push` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_rx_push`. | `m_qspi_shifter.sv:40` |
| `o_rx_wdata` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_rx_wdata`. | `m_qspi_shifter.sv:40` |
| `i_rx_full` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_rx_full`. | `m_qspi_shifter.sv:40` |
| `o_st_valid` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_st_valid`. | `m_qspi_shifter.sv:40` |
| `i_st_ready` | input | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Input control/handshake named `i_st_ready`. | `m_qspi_shifter.sv:40` |
| `o_st_data` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_st_data`. | `m_qspi_shifter.sv:40` |
| `o_oe` | output | `[3:0]` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Output data or configuration named `o_oe`. | `m_qspi_shifter.sv:40` |
| `o_mosi` | output | `[3:0]` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Output data or configuration named `o_mosi`. | `m_qspi_shifter.sv:40` |
| `i_miso` | input | `[3:0]` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Input data or configuration named `i_miso`. | `m_qspi_shifter.sv:40` |

Parameters: `LPARA_ENDIANNESS_LITTLE=1'b0`; `LPARA_ENDIANNESS_BIG=1'b1`; `LPARA_ENDIANNESS=LPARA_ENDIANNESS_LITTLE`.

### 5.18 `m_qspi_shifter_cap_reg`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk` | input | `1` | i_clk clock | clock | custom internal signal | Input clock named `i_clk`. | `m_qspi_shifter.sv:908` |
| `i_rst_n` | input | `1` | i_rst_n reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n`. | `m_qspi_shifter.sv:908` |
| `i_load` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_load`. | `m_qspi_shifter.sv:908` |
| `i_d` | input | `[3:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_d`. | `m_qspi_shifter.sv:908` |
| `o_d` | output | `[3:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_d`. | `m_qspi_shifter.sv:908` |
| `o_shift_left` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_shift_left`. | `m_qspi_shifter.sv:908` |

Parameters: none..

### 5.19 `m_qspi_shifter_out_reg`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk` | input | `1` | i_clk clock | clock | custom internal signal | Input clock named `i_clk`. | `m_qspi_shifter.sv:886` |
| `i_rst_n` | input | `1` | i_rst_n reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n`. | `m_qspi_shifter.sv:886` |
| `i_load` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_load`. | `m_qspi_shifter.sv:886` |
| `i_d` | input | `[3:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_d`. | `m_qspi_shifter.sv:886` |
| `o_d` | output | `[3:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_d`. | `m_qspi_shifter.sv:886` |

Parameters: none..

### 5.20 `m_qspi_shifter_rx_sreg`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk` | input | `1` | i_clk clock | clock | custom internal signal | Input clock named `i_clk`. | `m_qspi_shifter.sv:847` |
| `i_rst_n` | input | `1` | i_rst_n reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n`. | `m_qspi_shifter.sv:847` |
| `o_d` | output | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_d`. | `m_qspi_shifter.sv:847` |
| `i_shift_left` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_shift_left`. | `m_qspi_shifter.sv:847` |
| `i_mode` | input | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_mode`. | `m_qspi_shifter.sv:847` |
| `i_reg0` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_reg0`. | `m_qspi_shifter.sv:847` |
| `i_reg1` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_reg1`. | `m_qspi_shifter.sv:847` |
| `i_reg2` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_reg2`. | `m_qspi_shifter.sv:847` |
| `i_reg3` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_reg3`. | `m_qspi_shifter.sv:847` |

Parameters: none..

### 5.21 `m_qspi_shifter_tx_sreg`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk` | input | `1` | i_clk clock | clock | custom internal signal | Input clock named `i_clk`. | `m_qspi_shifter.sv:800` |
| `i_rst_n` | input | `1` | i_rst_n reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n`. | `m_qspi_shifter.sv:800` |
| `i_d` | input | `[31:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_d`. | `m_qspi_shifter.sv:800` |
| `i_load` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_load`. | `m_qspi_shifter.sv:800` |
| `i_shift_left` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_shift_left`. | `m_qspi_shifter.sv:800` |
| `i_mode` | input | `[1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_mode`. | `m_qspi_shifter.sv:800` |
| `o_reg0` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_reg0`. | `m_qspi_shifter.sv:800` |
| `o_reg1` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_reg1`. | `m_qspi_shifter.sv:800` |
| `o_reg2` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_reg2`. | `m_qspi_shifter.sv:800` |
| `o_reg3` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_reg3`. | `m_qspi_shifter.sv:800` |

Parameters: none..

### 5.22 `m_qspi_sync_fifo`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_qspi` | input | `1` | qspi clock | clock | custom internal signal | Input clock named `i_clk_qspi`. | `m_qspi_sync_fifo.sv:29` |
| `i_rst_n_qspi` | input | `1` | qspi reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_qspi`. | `m_qspi_sync_fifo.sv:29` |
| `i_flush` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_flush`. | `m_qspi_sync_fifo.sv:29` |
| `i_push` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_push`. | `m_qspi_sync_fifo.sv:29` |
| `i_wdata` | input | `[PARA_DATA_W-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_wdata`. | `m_qspi_sync_fifo.sv:29` |
| `i_pop` | input | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Input control/handshake named `i_pop`. | `m_qspi_sync_fifo.sv:29` |
| `o_rdata` | output | `[PARA_DATA_W-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_rdata`. | `m_qspi_sync_fifo.sv:29` |
| `o_full` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_full`. | `m_qspi_sync_fifo.sv:29` |
| `o_empty` | output | `1` | module-local; see clock/reset inputs | control/handshake | custom internal signal | Output control/handshake named `o_empty`. | `m_qspi_sync_fifo.sv:29` |
| `o_level` | output | `[LPARA_LVL_W-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_level`. | `m_qspi_sync_fifo.sv:29` |

Parameters: `PARA_DATA_W=32`; `PARA_DEPTH=32`; `LPARA_PTR_W=$clog2(PARA_DEPTH)`; `LPARA_LVL_W=$clog2(PARA_DEPTH) + 1`.

### 5.23 `m_qspi_top`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_qspi` | input | `1` | qspi clock | clock | custom internal signal | Input clock named `i_clk_qspi`. | `m_qspi_top.sv:88` |
| `i_rst_n_qspi` | input | `1` | qspi reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_qspi`. | `m_qspi_top.sv:88` |
| `i_clk_apb` | input | `1` | apb clock | clock | APB/custom APB bridge | Input clock named `i_clk_apb`. | `m_qspi_top.sv:88` |
| `i_rst_n_apb` | input | `1` | apb reset | active-low reset | APB/custom APB bridge | Input active-low reset named `i_rst_n_apb`. | `m_qspi_top.sv:88` |
| `i_clk_ahb` | input | `1` | ahb clock | clock | custom internal signal | Input clock named `i_clk_ahb`. | `m_qspi_top.sv:88` |
| `i_rst_n_ahb` | input | `1` | ahb reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_ahb`. | `m_qspi_top.sv:88` |
| `i_clk_dma` | input | `1` | dma clock | clock | DMA request/clear handshake | Input clock named `i_clk_dma`. | `m_qspi_top.sv:88` |
| `i_rst_n_dma` | input | `1` | dma reset | active-low reset | DMA request/clear handshake | Input active-low reset named `i_rst_n_dma`. | `m_qspi_top.sv:88` |
| `i_apb_paddr` | input | `[PARA_APB_ADDR_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_apb_paddr`. | `m_qspi_top.sv:88` |
| `i_apb_psel` | input | `1` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_apb_psel`. | `m_qspi_top.sv:88` |
| `i_apb_penable` | input | `1` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_apb_penable`. | `m_qspi_top.sv:88` |
| `i_apb_pwrite` | input | `1` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_apb_pwrite`. | `m_qspi_top.sv:88` |
| `i_apb_pwdata` | input | `[PARA_APB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Input data or configuration named `i_apb_pwdata`. | `m_qspi_top.sv:88` |
| `o_apb_pready` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_apb_pready`. | `m_qspi_top.sv:88` |
| `o_apb_prdata` | output | `[PARA_APB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Output data or configuration named `o_apb_prdata`. | `m_qspi_top.sv:88` |
| `o_apb_pslverr` | output | `1` | module-local; see clock/reset inputs | data or configuration | APB/custom APB bridge | Output data or configuration named `o_apb_pslverr`. | `m_qspi_top.sv:88` |
| `i_ahb_haddr` | input | `[PARA_AHB_ADDR_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | AHB-like interface | Input data or configuration named `i_ahb_haddr`. | `m_qspi_top.sv:88` |
| `i_ahb_htrans` | input | `[1:0]` | module-local; see clock/reset inputs | data or configuration | AHB-like interface | Input data or configuration named `i_ahb_htrans`. | `m_qspi_top.sv:88` |
| `i_ahb_hwrite` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ahb_hwrite`. | `m_qspi_top.sv:88` |
| `i_ahb_hwdata` | input | `[PARA_AHB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ahb_hwdata`. | `m_qspi_top.sv:88` |
| `i_ahb_hsel` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_ahb_hsel`. | `m_qspi_top.sv:88` |
| `o_ahb_hrdata` | output | `[PARA_AHB_DATA_WIDTH-1:0]` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_ahb_hrdata`. | `m_qspi_top.sv:88` |
| `o_ahb_hreadyout` | output | `1` | module-local; see clock/reset inputs | control/handshake | valid/ready handshake | Output control/handshake named `o_ahb_hreadyout`. | `m_qspi_top.sv:88` |
| `o_ahb_hresp` | output | `1` | module-local; see clock/reset inputs | data or configuration | AHB-like interface | Output data or configuration named `o_ahb_hresp`. | `m_qspi_top.sv:88` |
| `o_int_irq` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_int_irq`. | `m_qspi_top.sv:88` |
| `o_dma_rx_req` | output | `1` | module-local; see clock/reset inputs | control/handshake | DMA request/clear handshake | Output control/handshake named `o_dma_rx_req`. | `m_qspi_top.sv:88` |
| `i_dma_rx_clr` | input | `1` | module-local; see clock/reset inputs | control/handshake | DMA request/clear handshake | Input control/handshake named `i_dma_rx_clr`. | `m_qspi_top.sv:88` |
| `o_dma_tx_req` | output | `1` | module-local; see clock/reset inputs | control/handshake | DMA request/clear handshake | Output control/handshake named `o_dma_tx_req`. | `m_qspi_top.sv:88` |
| `i_dma_tx_clr` | input | `1` | module-local; see clock/reset inputs | control/handshake | DMA request/clear handshake | Input control/handshake named `i_dma_tx_clr`. | `m_qspi_top.sv:88` |
| `o_sclk` | output | `1` | o_sclk clock | clock | QSPI serial pins/control | Output clock named `o_sclk`. | `m_qspi_top.sv:88` |
| `o_csn` | output | `1` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Output data or configuration named `o_csn`. | `m_qspi_top.sv:88` |
| `o_oe` | output | `[3:0]` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Output data or configuration named `o_oe`. | `m_qspi_top.sv:88` |
| `o_mosi` | output | `[3:0]` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Output data or configuration named `o_mosi`. | `m_qspi_top.sv:88` |
| `i_miso` | input | `[3:0]` | module-local; see clock/reset inputs | data or configuration | QSPI serial pins/control | Input data or configuration named `i_miso`. | `m_qspi_top.sv:88` |

Parameters: `PARA_APB_ADDR_WIDTH=16`; `PARA_APB_DATA_WIDTH=32`; `PARA_AHB_ADDR_WIDTH=32`; `PARA_AHB_DATA_WIDTH=32`; `PARA_APB_BASE_ADDRESS=32'h0000_0000`; `PARA_AHB_BASE_ADDRESS=32'h0000_0000`; `PARA_APB_ASYNC_FIFO_DEPTH=4`; `PARA_AHB_SYNC_FIFO_DEPTH=8`; `PARA_QSPI_TX_FIFO_DEPTH=32`; `PARA_QSPI_RX_FIFO_DEPTH=32`; `PARA_BUS_CLK_TIMEOUT=5000`; `PARA_MEM_CACHE_COUNT=8`; `PARA_MEM_CACHE_WIDTH=32`; `PARA_PREFETCH_LENGTH=8`; `LPARA_TX_LVL_W=$clog2(PARA_QSPI_TX_FIFO_DEPTH) + 1`; `LPARA_RX_LVL_W=$clog2(PARA_QSPI_RX_FIFO_DEPTH) + 1`; `LPARA_TMO_CNT_W=$clog2(PARA_BUS_CLK_TIMEOUT + 32'd1)`; `LPARA_APB_FIFO_W=32'd1 + PARA_APB_ADDR_WIDTH + PARA_APB_DATA_WIDTH`.

### 5.24 `m_qspi_bit_sync`
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk_dst` | input | `1` | dst clock | clock | custom internal signal | Input clock named `i_clk_dst`. | `m_qspi_bit_sync.sv:16` |
| `i_rst_n_dst` | input | `1` | dst reset | active-low reset | custom internal signal | Input active-low reset named `i_rst_n_dst`. | `m_qspi_bit_sync.sv:16` |
| `i_data` | input | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Input data or configuration named `i_data`. | `m_qspi_bit_sync.sv:16` |
| `o_data` | output | `1` | module-local; see clock/reset inputs | data or configuration | custom internal signal | Output data or configuration named `o_data`. | `m_qspi_bit_sync.sv:16` |

Parameters: none..

### 5.25 `m_legacy_lib_sync_rising_edge_async_reset_n` (external)
| Port | Direction | Width | Clock / reset domain | Kind | Protocol | Function | Evidence |
|---|---|---:|---|---|---|---|---|
| `i_clk` | input | 1 | destination clock | clock | level synchronizer | Destination sampling clock. | `m_qspi_pulse_sync.sv:77-84` |
| `i_async_reset_n` | input | 1 | destination reset | active-low reset | level synchronizer | Asynchronous active-low reset. | `m_qspi_pulse_sync.sv:77-84` |
| `i_async` | input | 1 | asynchronous source | control/handshake | level synchronizer | Asynchronous level presented for synchronization. | `m_qspi_pulse_sync.sv:77-84` |
| `o_sync` | output | 1 | destination clock | control/handshake | level synchronizer | Synchronized level output. | `m_qspi_pulse_sync.sv:77-84` |

## 6. CSR map
Source: derived from RTL `C:\HQuan\102_MyGithub\VLSIT_OPEN_IP_CORE\017_QSPI_Controller\legacy_rtl_v21\m_qspi_reg_cfg.sv` lines 154-175 and readback/write logic lines 471-568, 598-670. Existing workbook `C:\HQuan\102_MyGithub\VLSIT_OPEN_IP_CORE\017_QSPI_Controller\spec\qspi_CSR_Specification_RTL.xlsx` describes a different register map and is not used. A source-derived `baseline_regs.json` is saved in the task folder. The CSR generator cannot validate or fill an accurate baseline workbook: its mandatory R-067 rule requires a read-only version register at offset 0x0, while this RTL decodes `CR` at 0x00 and `VERSION` at 0x48. The validator rejected the accurate map for that mismatch; no misleading workbook is produced.

| Offset | Register | Field summary | Access summary | Reset summary | Function | Evidence |
|---:|---|---|---|---|---|---|
| 0x00 | CR | PRESCALER, PMM/APMS, interrupt enables, FIFO thresholds, PTCEN, ABORT, EN | rw; ABORT has hardware clear | 0 | Engine control and polling/IRQ configuration | m_qspi_reg_cfg.sv:495-500,598-620 |
| 0x04 | DCR | FSIZE, CKMODE | rw | 0 | Flash size and serial clock mode | m_qspi_reg_cfg.sv:502-503,621-624 |
| 0x08 | SR | RXFLEVEL, TXFLEVEL, BUSY, STOF, SMF, RXFTF, TXFTF, TCF, TEF | ro | status reset 0; FIFO levels live | Live state and sticky flags | m_qspi_reg_cfg.sv:496-500,509-511,676-699 |
| 0x0C | FCR | flag-clear commands [5:0] | write-only action; read 0 | 0 | Clears selected SR flags | m_qspi_reg_cfg.sv:478-490,691-698 |
| 0x10 | DLR | DL[31:0] | rw | 0 | Indirect byte count minus one; all-ones special case | m_qspi_reg_cfg.sv:504,626-628 |
| 0x14 | CCR | DDRM, SIOO, FMODE, DMODE, DCYC, ABSIZE/ABMODE, ADSIZE/ADMODE, IMODE, INSTRUCTION | rw | 0 | Transfer mode and phase configuration | m_qspi_reg_cfg.sv:479-485,629-642 |
| 0x18 | AR | AR[31:0] | rw | 0 | Flash address | m_qspi_reg_cfg.sv:486,643-645 |
| 0x1C | ABR | ABR[31:0] | rw | 0 | Alternate bytes | m_qspi_reg_cfg.sv:487,646-648 |
| 0x20 | DR | data[31:0] | mode-dependent FIFO access | 0 / dynamic | TX push, RX pop or poll status | m_qspi_reg_cfg.sv:472-480,355-367 |
| 0x24 | PSMKR | PSMKR[31:0] | rw | 0 | Polling mask | m_qspi_reg_cfg.sv:488,649 |
| 0x28 | PSMAR | PSMAR[31:0] | rw | 0 | Polling match value | m_qspi_reg_cfg.sv:489,650 |
| 0x2C | PIR | INTERVAL[15:0] | rw | 0 | Polling interval | m_qspi_reg_cfg.sv:490,651 |
| 0x30 | PTR | TIMEOUT[31:0] | rw | 0 | Status polling timeout (separate from AHB XIP timeout) | m_qspi_reg_cfg.sv:491,652 |
| 0x34 | DMACR | RXUDRIE, TXOVRIE, RXDMAEN, TXDMAEN | rw | 0 | DMA request enables and DMA error IRQ enables | m_qspi_reg_cfg.sv:492,655-660 |
| 0x38 | DMASR | RXUDRF, TXOVRF | ro sticky | 0 | DMA overrun/underrun flags | m_qspi_reg_cfg.sv:493,696-699 |
| 0x3C | DMAFCR | clear RXUDRF, TXOVRF | write-only action; read 0 | 0 | Clears DMA status flags | m_qspi_reg_cfg.sv:494,691-699 |
| 0x40 | DLY | CSIDLE, CSH, CSS | rw | 0 | Chip-select setup/hold/idle delays | m_qspi_reg_cfg.sv:495,662-665 |
| 0x44 | CACHE_CTRL | CACHE_EN[0], FLUSH command[1] | rw plus write action | CACHE_EN=1 | XIP cache enable and flush | m_qspi_reg_cfg.sv:497,666-668 |
| 0x48 | VERSION | major[31:16], minor[15:0] | ro | 0x0001_0001 | RTL version constant | m_qspi_reg_cfg.sv:498,535-536 |

## 7. Software sequence (basic configuration)
| Step | Action | Register / offset | Value | Wait or condition | Purpose | Evidence |
|---:|---|---|---|---|---|---|
| 1 | Read | VERSION (0x48) | expect 0x0001_0001 | after reset | Identify RTL revision before using the driver. | m_qspi_reg_cfg.sv:535-536 |
| 2 | Write if needed | XIP_TIMEOUT (planned 0x4C) | 16..1,048,576 HCLK cycles | while APB bridge is idle; APB completion waits for HCLK-domain application | Set the AHB XIP read timeout; reset default remains PARA_BUS_CLK_TIMEOUT (default 5000). | planned change to m_qspi_reg_cfg.sv and m_qspi_ahb_if.sv |
| 3 | Write | DCR (0x04), CR (0x00) | flash FSIZE/clock mode; prescaler and EN | engine idle | Set flash size, clock mode and enable the engine. | m_qspi_reg_cfg.sv:621-624,598-620 |
| 4 | Write | CCR (0x14) | FMODE=memory mapped; phase/opcode/dummy settings | engine idle; flash configured for selected read command | Configure flash read phases and select XIP mode. | m_qspi_reg_cfg.sv:629-642 |
| 5 | Read | AHB XIP window | target address | HREADYOUT completes, or HRESP indicates error/timeout | Fetch mapped flash data; the configured timeout bounds a stalled read. | m_qspi_ahb_if.sv:281-330 |

## 8. Requirement and modification analysis
### 8.1 Requirement
Make the current AHB XIP read timeout configurable by a software-visible CSR, retain all existing register addresses, reset values and field locations, preserve local RTL coding style, and correct a source-confirmed TX DMA byte-count defect. The existing status-poll timeout at PTR (0x30) remains independent and unchanged.

### 8.2 Mapping to the RTL
| Requirement item | Module | Code region | Why this location | Evidence |
|---|---|---|---|---|
| Software timeout CSR and read/write behavior | `m_qspi_reg_cfg` | address index/decode; read mux; reset/write case; APB response | Owns all software-visible CSR state and currently maps index 18 at 0x48. | `m_qspi_reg_cfg.sv:154-175,318-368,471-568,598-670,780-794` |
| Transfer timeout threshold in HCLK cycles | `m_qspi_ahb_if` | timeout width/compare/counter and accepted address phase | Counter and ERROR response live in the AHB clock domain. | `m_qspi_ahb_if.sv:67-68,151,281-283,297-333,420-441` |
| Configuration and safe CDC wiring | `m_qspi_top` | AHB IF and CSR instances, timeout and pulse synchronizer connections | Top owns QSPI/HCLK clocks and can reuse the existing toggle/ack `m_qspi_pulse_sync`. | `m_qspi_top.sv:76-88,355-379,416-454` |
| TX FIFO acceptance and DMA byte accounting | `m_qspi_reg_cfg` | TX push/full and counter update | Data is accepted only when `w_tx_push` is true. | `m_qspi_reg_cfg.sv:363-368,707-708,827-830` |

### 8.3 Strategies (at most three, ranked, one recommended)
| Strategy | Functional coverage | RTL change size | Software-flow impact | New module | Interface and compatibility | Risk |
|---|---|---|---|---|---|---|
| A (recommended): add `XIP_TIMEOUT` at 0x4C and use existing toggle/ack pulse synchronizer with bundled stable payload | Full XIP AHB timeout control plus corrected TX accepted-byte accounting | Three existing RTL modules; one CSR index/read/write path; one pulse-sync instance; HCLK counter sizing/snapshot | Software writes the new CSR before XIP use; default remains existing parameter value | none | Existing offsets and field positions remain unchanged; new CSR occupies unused word index 19 | Requires a sound bundled-data CDC contract and APB write response wait until HCLK applies the value; mitigated by holding payload stable until sync busy returns low. |
| B: extend reserved bits in CACHE_CTRL for timeout | Full timeout control | Fewer address-decode changes, but repurposes a different function’s reserved fields | Software must program a cache-control register for timeout | none | Existing address and current fields unchanged | Semantic coupling of cache control and timeout is confusing and may make future CSR use harder; not recommended. |
| C: retain fixed parameter only | No run-time timeout control | No RTL change | No software change | none | Full binary compatibility | Does not satisfy user requirement; listed only as a fallback. |

### 8.4 Affected files
| Module / artifact | File | Code region | Proposed change | Reason |
|---|---|---|---|---|
| `m_qspi_reg_cfg` | `legacy_rtl_v21/m_qspi_reg_cfg.sv` | index/decode, rdata, reset/write, response, DMA count | Add XIP timeout register at 0x4C; validate 16..2^20 and reserved bits; hold APB response until CDC applied; count DMA bytes only on accepted FIFO push and return PSLVERR on full DR write. | CSR source and confirmed BUG-001. |
| `m_qspi_top` | `legacy_rtl_v21/m_qspi_top.sv` | timeout signal declarations and instances | Connect CSR timeout payload/valid to AHB IF through existing pulse synchronizer; pass source busy/destination pulse. | Avoid incoherent multi-bit crossing. |
| `m_qspi_ahb_if` | `legacy_rtl_v21/m_qspi_ahb_if.sv` | timeout parameter/localparams, inputs, counter compare and accepted request | Use a 21-bit timeout value, reset to PARA_BUS_CLK_TIMEOUT, capture synchronized update and snapshot active threshold per accepted AHB read. | Support runtime configuration and ensure current read limit does not change mid-transfer. |
| Analysis / plan | `rtl_ip_report.md` | sections 1–9 | Record baseline, findings, planned behavior, gate and later implementation evidence. | Mandatory reviewable task record. |
| Existing analysis note | `legacy_rtl_v21/vlsit_rtl_analysis.md` | findings table and analysis addendum | After implementation, update F-03 status and add a short note linking the approved timeout/bug change and evidence. | User explicitly requested the analysis file be updated. |
| CSR inventory | `rtl_ip_change_qspi_timeout_20261121/baseline_regs.json` and future `regs.json` | register map | Keep an RTL-derived inventory; no accurate workbook can be produced by current generator because it mandates VERSION at 0x0. | Do not use the unrelated newer workbook or generate a false map. |

### 8.5 Style profile
| Convention | Current RTL evidence | Rule applied to the change |
|---|---|---|
| Module/file names | `m_qspi_reg_cfg.sv:42`, `m_qspi_ahb_if.sv:33` | Keep existing `m_*` names; no module rename. |
| Sequential state | `m_qspi_reg_cfg.sv:598`; `m_qspi_ahb_if.sv:420` | Keep `always_ff @(posedge ..., negedge ...)`, active-low asynchronous reset, existing register naming. |
| Combinational logic | `m_qspi_reg_cfg.sv:472`; `m_qspi_ahb_if.sv:285` | Use named `always_comb begin : p_com_*`, `assign` conventions, and current signal prefixes. |
| Formatting/comments | `m_qspi_reg_cfg.sv:318-368` | Preserve two-space indentation, aligned declarations, section separators and concise REQ/FUNC comments. No reformat or font changes. |

Format change requested by the user: none. Existing coding style is to remain unchanged.

### 8.6 Minimal-change rationale
A dedicated word at 0x4C keeps the meanings of CR, PTR and CACHE_CTRL independent and avoids altering existing offsets. The 21-bit field represents the currently documented range of 16 through 1,048,576 HCLK cycles; reset uses the existing `PARA_BUS_CLK_TIMEOUT` value (default 5000), preserving the default behavior. Invalid writes (upper reserved bits nonzero or cycles below 16) are planned to return PSLVERR and leave the programmed value unchanged. The source data is kept stable while `m_qspi_pulse_sync` completes its QSPI↔HCLK request/ack round trip; the AHB interface captures the update and snapshots the limit when it accepts a read, so an in-flight read retains its original limit. The existing PTR polling timeout and its control fields remain untouched. No CPOL/CPHA, AHB protocol, filelist, synchronizer-library or other findings are included in this change.

### 8.7 CSR delta
| Register | Baseline state | New state | Offset | Free-range evidence | Policy | Approval |
|---|---|---|---:|---|---|---|
| CR, DCR, SR, FCR, DLR, CCR, AR, ABR, DR, PSMKR, PSMAR, PIR, PTR, DMACR, DMASR, DMAFCR, DLY, CACHE_CTRL, VERSION | Existing fields/offsets unchanged; VERSION reset/read value 0x0001_0001 | Same offsets/fields/reset values; VERSION value becomes 0x0001_0002 to indicate a backward-compatible minor addition | 0x00–0x48 | Existing decoder accepts word indexes 0..18 (`PADDR[6:2] <= ENUM_REG_VERSION`); 0x4C is index 19 and currently unmapped; enum is 5-bit. | unchanged | Pending user approval |
| XIP_TIMEOUT | No register; AHB threshold is fixed by `PARA_BUS_CLK_TIMEOUT` | `timeout_cycles[20:0]`, RW; reset=`PARA_BUS_CLK_TIMEOUT` (default 5000); bits [31:21] reserved; valid range 16..1,048,576 HCLK cycles | 0x4C | Next aligned word after last mapped word 0x48; current RTL returns PSLVERR for unmapped word index. | added-free | Pending user approval |

The CSR tool limitation is explicit: `vlsit_csr_tool.py validate` rejects the accurate baseline JSON because its rule R-067 requires `qspi_version` at 0x00; this RTL instead maps `CR` at 0x00 and `VERSION` at 0x48. The existing workbook in `spec/` has a different register map. A source-accurate CSR workbook is therefore not included in this plan; the report table and JSON inventory remain the evidence unless the user approves a different workbook process.

### 8.8 Software-sequence delta
Add one optional APB write to `XIP_TIMEOUT` (0x4C) before issuing XIP reads when the default timeout is not suitable. Writing a valid value completes only after the HCLK-domain copy has been updated. Existing firmware that uses the default timeout need not write this register. PTR (0x30) continues to configure status polling and does not configure AHB XIP timeout.

### 8.9 Pre-existing defects
| ID | RTL evidence | Observed behavior | Required behavior | Evidence | Status | Decision date |
|---|---|---|---|---|---|---|
| BUG-001 | `m_qspi_reg_cfg.sv:363-368,707-708,827-830` | A write to DR in indirect-write mode is counted toward DLR even when TX FIFO full prevents `w_tx_push`; later DMA request can be suppressed even though the data word was not accepted. APB currently returns success for this mapped access. | Increment TX byte count only when `w_tx_push` accepts the word. For a full-FIFO DR write, preserve the existing TXOVRF sticky flag and return PSLVERR so a bus master can detect that the word was rejected. | Static RTL trace: push is gated by `~i_tx_full`; counter currently gates only on `w_wr_dr` and mode; error response checks only mapping (`m_qspi_reg_cfg.sv:791-794`). | PENDING | — |

The correction is a separate approved item from XIP timeout functionality. No bug is modified until the approval gate records the user decision.

### 8.10 Test plan
| Test | Kind | What it checks | Requirement item | Expected on baseline | Expected on modified | Source of the expected value |
|---|---|---|---|---|---|---|
| Existing behavior and default timeout | basic | Reset/version CSR, existing offsets, and default 5000-cycle XIP timeout are unchanged. | compatibility | pass | pass | Current parameter default and RTL map. |
| Programmable XIP timeout | feature | Write minimum/default/maximum valid limits, reject invalid values, verify HCLK threshold, per-read snapshot, and APB completion after CDC acknowledgement. | runtime timeout configuration | fail | pass | Approved range/behavior in §8.6. |
| TX FIFO full and DMA count | feature | A full DR write is rejected with PSLVERR, does not push/count bytes, retains TXOVRF, and DMA condition remains based on accepted bytes. | BUG-001 | fail | pass | `w_tx_push`, TXOVRF and DMA count requirements in §8.9. |

Validation commands: after approval, use the repository lint-diff checker if the required simulator/lint tool and missing synchronizer library are available. Do not add or run tests for this task unless the user explicitly asks for testing; the rows above define expected behavior only. No RTL check was run before approval.

### 8.11 Budget and approval
| Item | Value |
|---|---|
| Change budget | At most 3.0% (134 added+deleted code lines) of baseline RTL code lines, excluding comments/blank lines. |
| Baseline RTL code lines | 4,465 nonblank, non-comment lines in the saved 21-file snapshot; no RTL files have been changed. |
| Maximum files changed | Three RTL files plus report/analysis notes and task-local CSR inventory files. |
| New modules | none; reuse existing `m_qspi_pulse_sync`. |
| Register policy | Existing registers and fields unchanged; add `XIP_TIMEOUT` at unused 0x4C; preserve default 5000 unless parameter override is configured. |
| CSR workbook exception | `vlsit_csr_tool.py` cannot represent this legacy map because of mandatory version-at-zero rule. Plan leaves the unrelated existing workbook untouched and records the exact map in this report. |

Plan version 1 proposes the changes and defect behavior above. Do you approve plan version 1, including the listed RTL files, the BUG-001 correction (including PSLVERR on a DR write while TX FIFO is full), the timeout behavior, the software-sequence change, the test expectations and the validation commands? Reply APPROVE, REVISE, or STOP.

