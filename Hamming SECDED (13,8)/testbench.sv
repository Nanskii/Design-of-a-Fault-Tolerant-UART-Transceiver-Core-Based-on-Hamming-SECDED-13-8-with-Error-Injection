`timescale 1ns / 1ps

module tb_secded;
    reg         clk;
    reg         rst_n;
    reg         en;
    reg  [7:0]  data_in;
    reg  [12:0] err_mask;

    wire [12:0] encoded_cw;
    wire [12:0] corrupted_cw;
    wire [7:0]  data_out;
    wire        sec_fixed;
    wire        ded_error;

    integer i;
    integer pass_count = 0;
    integer fail_count = 0;

    // Instansiasi Encoder
    secded_encoder u_enc (
        .clk          (clk),
        .rst_n        (rst_n),
        .en           (en),
        .data_in      (data_in),
        .codeword_out (encoded_cw)
    );

    // Simulasi Error Injection (XOR dengan err_mask)
    assign corrupted_cw = encoded_cw ^ err_mask;

    // Instansiasi Decoder
    secded_decoder u_dec (
        .clk         (clk),
        .rst_n       (rst_n),
        .en          (en),
        .codeword_in (corrupted_cw),
        .data_out    (data_out),
        .sec_fixed   (sec_fixed),
        .ded_error   (ded_error)
    );

    // Pembangkit Clock 100 MHz (Periode 10ns)
    always #5 clk = ~clk;

    initial begin
        // Untuk menampilkan gelombang sinyal di EPWave / GTKWave
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_secded);

        // Inisialisasi awal
        clk      = 0;
        rst_n    = 0;
        en       = 0;
        data_in  = 8'h00;
        err_mask = 13'd0;

        #20 rst_n = 1;
        en = 1;

        $display("=========================================================");
        $display("   MULAI SIMULASI SELF-CHECKING HAMMING SECDED (13,8)    ");
        $display("=========================================================");

        // ---------------------------------------------------------
        // SKENARIO 1: Transmisi Normal (0-Bit Error)
        // ---------------------------------------------------------
        data_in  = 8'h41; // Karakter ASCII 'A' (0100_0001)
        err_mask = 13'd0;
        #20; // Tunggu 2 siklus clock (1 untuk encoder, 1 untuk decoder)
        if (data_out === 8'h41 && sec_fixed === 1'b0 && ded_error === 1'b0) begin
            $display("[PASS] Normal Mode | In: %h | Out: %h | SEC:%b DED:%b", data_in, data_out, sec_fixed, ded_error);
            pass_count = pass_count + 1;
        end else begin
            $display("[FAIL] Normal Mode | In: %h | Out: %h | SEC:%b DED:%b", data_in, data_out, sec_fixed, ded_error);
            fail_count = fail_count + 1;
        end

        // ---------------------------------------------------------
        // SKENARIO 2: Injeksi 1-Bit Error di Semua Posisi (Bit 0..12)
        // ---------------------------------------------------------
        data_in = 8'hA5; // Data uji 1010_0101
        for (i = 0; i < 13; i = i + 1) begin
            err_mask = (13'd1 << i); // Rusak tepat 1 bit pada posisi ke-i
            #20;
            if (data_out === 8'hA5 && sec_fixed === 1'b1 && ded_error === 1'b0) begin
                $display("[PASS] 1-Bit Error (Bit %2d) | Out: %h (Fixed) | SEC:%b DED:%b", i, data_out, sec_fixed, ded_error);
                pass_count = pass_count + 1;
            end else begin
                $display("[FAIL] 1-Bit Error (Bit %2d) | Out: %h | SEC:%b DED:%b", i, data_out, sec_fixed, ded_error);
                fail_count = fail_count + 1;
            end
        end

        // ---------------------------------------------------------
        // SKENARIO 3: Injeksi 2-Bit Error (Deteksi Galat Ganda)
        // ---------------------------------------------------------
        data_in  = 8'h3C; // Data uji 0011_1100
        err_mask = (13'd1 << 3) | (13'd1 << 9); // Rusak bit ke-3 dan bit ke-9 bersamaan
        #20;
        if (sec_fixed === 1'b0 && ded_error === 1'b1) begin
            $display("[PASS] 2-Bit Error (Bit 3 & 9) | Terdeteksi DED:%b | SEC:%b", ded_error, sec_fixed);
            pass_count = pass_count + 1;
        end else begin
            $display("[FAIL] 2-Bit Error (Bit 3 & 9) | Out: %h | SEC:%b DED:%b", data_out, sec_fixed, ded_error);
            fail_count = fail_count + 1;
        end

        $display("=========================================================");
        $display("   HASIL AKHIR: %0d PASS, %0d FAIL", pass_count, fail_count);
        $display("=========================================================");
        $finish;
    end
endmodule