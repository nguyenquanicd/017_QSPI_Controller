# Master filelist: union of active synthesizable RTL profiles for this IP.
# Select the required top module and profile-specific defines at the tool invocation.
# Paths are relative to this file; invoke the simulator from this directory.
# Shared FIFO version QSPI is verified with (BUG-037): show-ahead read, o_rd_blk output.
# Changing it needs TC_AFIFO_CONTRACT and the full bug regression to pass before the pin moves.
# DEPENDENCY 001_AsyncGrayFIFO 68f6a485c0f8bce8aaf8951777a3af653c685568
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
m_qspi_mailbox.sv
m_qspi_cdc.sv
m_qspi_controller_engine.sv
m_qspi_event_sync.sv
m_qspi_indirect.sv
m_qspi_pin_mux.sv
m_qspi_reset_sync.sv
m_qspi_sync_bus.sv
m_qspi_target_engine.sv
m_qspi_target_tx_head.sv
m_qspi_tgt_fifo_clock.sv
m_qspi_xip_rsp_pack.sv
m_qspi_xip_serial.sv
csr/m_vlsit_csr_sync.sv
csr/m_vlsit_csr_qspi.sv
m_qspi.sv
