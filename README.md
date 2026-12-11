# Fault-Tolerant Hamming SECDED (13,8) UART Transceiver Core with Error Injection

**Mata Kuliah:** Aplikasi Sistem Digital — Fakultas Teknik Elektro, Telkom University  
**Tema:** Data Integrity & Error Coding (with Serial Communication Interface)

## Struktur Direktori
- `rtl/` : Kode sumber Verilog *synthesizable* bebas vendor (`uart_rx`, `uart_tx`, `uart_bypass_core`, `error_injector`, `secded_encoder`, `secded_decoder`, dan `uart_secded_core`).
- `tb/` : *Self-checking unit testbench* per modul (`tb_uart.v`, `tb_error_injector.v`, `tb_secded.v`) dan *testbench* integrasi sistem (`tb_uart_secded_core.v`).
- `fpga/` : Modul *top-level wrapper* (`top.v`) untuk papan virtual **DESim** maupun papan FPGA fisik.
- `librelane/` : Konfigurasi sintesis RTL-to-GDSII untuk `uart_secded_core` dan desain pembanding `uart_bypass_core`.

## Perintah Simulasi Cepat
### 1. Menggunakan Questa / ModelSim
```bash
# Uji Modul Hamming SECDED (Anggota 3)
vlog rtl/secded_encoder.v rtl/secded_decoder.v tb/tb_secded.v
vsim -c tb_secded -do "run -all; quit"

# Uji Modul UART (Anggota 1)
vlog rtl/uart_rx.v rtl/uart_tx.v tb/tb_uart.v
vsim -c tb_uart -do "run -all; quit"

# Uji Modul Error Injector (Anggota 2)
vlog rtl/error_injector.v tb/tb_error_injector.v
vsim -c tb_error_injector -do "run -all; quit"

# Uji Integrasi Penuh (Semua Modul)
vlog rtl/*.v tb/tb_uart_secded_core.v
vsim -c tb_uart_secded_core -do "run -all; quit"
```

### 2. Menggunakan Icarus Verilog
```bash
iverilog -o sim_secded rtl/secded_encoder.v rtl/secded_decoder.v tb/tb_secded.v && vvp sim_secded
iverilog -o sim_all rtl/*.v tb/tb_uart_secded_core.v && vvp sim_all
```

## Pembagian Tugas Kelompok
- **Anggota 1:** `uart_rx.v`, `uart_tx.v`, `uart_bypass_core.v`, `tb_uart.v`
- **Anggota 2:** `error_injector.v`, `uart_secded_core.v`, `tb_error_injector.v`
- **Anggota 3 (Kinan Fatih Putratama):** `secded_encoder.v`, `secded_decoder.v`, `tb_secded.v`
