// Master filelist: union of active synthesizable RTL profiles for this IP.
// Select the required top module and profile-specific defines at the tool invocation.
// Paths are relative to this file; invoke the simulator from this directory.
// Shared FIFO version QSPI is verified with (BUG-037): show-ahead read, o_rd_blk output.
// Changing it needs TC_AFIFO_CONTRACT and the full bug regression to pass before the pin moves.
// DEPENDENCY 001_AsyncGrayFIFO 2bac4392cb94602ca4c3a3d1eb478b71a13cfb05
// Synthesis must define VLSIT_SYNTHESIS: it replaces the simulation models of the shared
// synchronizers (delays, random metastability) by library cells. Simulation leaves it undefined.
../../000_Common/rtl_cells/VLSIT_CELL_CKINV.sv
../../000_Common/rtl_cells/VLSIT_CELL_CKMUX2.sv
../../000_Common/rtl_cells/VLSIT_CELL_DFF_RN.sv
../../000_Common/rtl_cells/VLSIT_CELL_INV.sv
../../000_Common/rtl_cells/VLSIT_CELL_MUX2.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_DFF_RN.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_DFF_SN.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_2FF_RN.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_2FF_SN.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_3FF_RN.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_3FF_SN.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_4FF_RN.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_4FF_SN.sv
../../000_Common/rtl_cells/VLSIT_CELL_TIEH.sv
../../000_Common/rtl_cells/VLSIT_CELL_TIEL.sv
../../000_Common/rtl_lib/m_vlsit_afifo_cell_sync.sv
../../000_Common/rtl_lib/m_vlsit_event_sync.sv
../../000_Common/rtl_lib/m_vlsit_rst_sync.sv
../../000_Common/rtl_lib/m_vlsit_tie.sv
m_qspi_apb_decode.sv
m_qspi_arbiter.sv
../../001_AsyncGrayFIFO/rtl/m_vlsit_afifo_mem.sv
../../001_AsyncGrayFIFO/rtl/m_vlsit_afifo_sync.sv
../../001_AsyncGrayFIFO/rtl/m_vlsit_afifo_rd.sv
../../001_AsyncGrayFIFO/rtl/m_vlsit_afifo_wr.sv
../../001_AsyncGrayFIFO/rtl/m_vlsit_afifo_top.sv
m_qspi_fifo_mem.sv
m_qspi_async_fifo.sv
m_qspi_axi_xip.sv
m_qspi_cfg_send.sv
m_qspi_mailbox.sv
m_qspi_cdc.sv
m_qspi_controller_engine.sv
m_qspi_dma_req.sv
m_qspi_eng_route.sv
m_qspi_event_sync.sv
m_qspi_fifo_level.sv
m_qspi_fifo_route.sv
m_qspi_indirect.sv
m_qspi_indirect_rsp.sv
m_qspi_pin_mux.sv
m_qspi_reset_sync.sv
m_qspi_rx_sampler.sv
m_qspi_serial_core.sv
m_qspi_sts_irq.sv
m_qspi_sync_bus.sv
m_qspi_target_engine.sv
m_qspi_target_tx_head.sv
m_qspi_tgt_cfg.sv
m_qspi_tgt_fifo_clock.sv
m_qspi_xip_rsp_pack.sv
m_qspi_xip_serial.sv
m_qspi_crc.sv
m_qspi_edc_seq.sv
m_qspi_code_apb.sv
m_qspi_code_axi.sv
m_qspi_code_serial.sv
m_qspi_xip_guard.sv
m_qspi_capture_dup.sv
m_qspi_watchdog.sv
m_qspi_csr_guard.sv
m_qspi_csr_map.sv
m_qspi_pad_if.sv
m_qspi_dcls_cmp.sv
m_qspi_dcls_serial.sv
m_qspi_dcls_axi.sv
m_qspi_dcls_apb.sv
m_qspi_bus_code_apb.sv
m_qspi_bus_code_axi.sv
m_qspi_pad_mon.sv
m_qspi_fault.sv
m_qspi_err_inj.sv
csr/m_vlsit_csr_sync.sv
csr/m_vlsit_csr_qspi.sv
m_qspi.sv
