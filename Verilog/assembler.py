import re, sys, subprocess, threading, tkinter as tk
from tkinter import filedialog, messagebox, scrolledtext
from typing import Dict, List, Tuple

#  Sabitler
NOP_WORD           = 0x00000013   # ADDI x0,x0,0
HEADER_NOP_COUNT   = 4
TRAIL_NOP_COUNT    = 4            # her komuttan sonra
BYTES_PER_REAL     = 4 * (1 + TRAIL_NOP_COUNT)  # 20

#  Yazmaç tablosu
REG: Dict[str, int] = {f"x{i}": i for i in range(32)}
REG.update({
    'zero':0,'ra':1,'sp':2,'gp':3,'tp':4,'t0':5,'t1':6,'t2':7,
    's0':8,'fp':8,'s1':9,'a0':10,'a1':11,'a2':12,'a3':13,'a4':14,
    'a5':15,'a6':16,'a7':17,'s2':18,'s3':19,'s4':20,'s5':21,'s6':22,
    's7':23,'s8':24,'s9':25,'s10':26,'s11':27,'t3':28,'t4':29,'t5':30,'t6':31
})
def reg(tok: str) -> int:
    if tok not in REG:
        raise ValueError(f"Bilinmeyen yazmaç: {tok}")
    return REG[tok]

def imm(tok: str) -> int:
    return int(tok, 0)

#  Kodlayıcı yardımcıları
def enc_r(rd, rs1, rs2, f3, f7, opc=0x33):
    return (f7<<25)|(rs2<<20)|(rs1<<15)|(f3<<12)|(rd<<7)|opc

def enc_i(rd, rs1, imm12, f3, opc):
    return ((imm12&0xfff)<<20)|(rs1<<15)|(f3<<12)|(rd<<7)|opc

def enc_s(rs1, rs2, imm12, f3, opc):
    return ((imm12>>5)<<25)|(rs2<<20)|(rs1<<15)|(f3<<12)|((imm12&0x1f)<<7)|opc

def enc_b(rs1, rs2, imm13, f3, opc):
    i=imm13 & 0x1fff
    return ((i>>12)<<31)|(((i>>5)&0x3f)<<25)|(rs2<<20)| \
           (rs1<<15)|(f3<<12)|(((i>>1)&0xf)<<8)|(((i>>11)&1)<<7)|opc

def enc_j(rd, imm21, opc):
    i=imm21 & 0x1fffff
    return ((i>>20)<<31)|(((i>>1)&0x3ff)<<21)|(((i>>11)&1)<<20)| \
           (((i>>12)&0xff)<<12)|(rd<<7)|opc

#  Assembler çekirdeği
class Assembler:
    def __init__(self):
        self.labels: Dict[str, int] = {}
        self.code:   List[str]      = []
        self.raw:    List[Tuple[int,str]] = []

    #  1. geçiş (etiketler) 
    def ingest(self, lines: List[str]) -> None:
        lbl = re.compile(r'^\s*([A-Za-z_]\w*)\s*:\s*(.*)$')
        for n, raw in enumerate(lines, 1):
            line = re.split(r'#|//|;', raw)[0].rstrip()
            if not line:
                continue
            m = lbl.match(line)
            if m:
                label, rest = m.groups()
                if label in self.labels:
                    sys.exit(f"Çift etiket: {label} (satır {n})")
                self.labels[label] = len(self.code)
                line = rest.strip()
                if not line:
                    continue
            self.code.append(line)
            self.raw.append((n, raw.rstrip()))

    #  2. geçiş (machine code) 
    def assemble(self) -> List[int]:
        words_real: List[int] = []
        for pc, asm in enumerate(self.code):
            t = [x.strip() for x in re.split(r'[,\s]+', asm) if x.strip()]
            op, a = t[0].upper(), t[1:]
            try:
                words_real.append(self._enc(op, a, pc))
            except Exception as e:
                ln, txt = self.raw[pc]
                sys.exit(f"Hata (satır {ln}): {txt}\n ↳ {e}")

        #  NOP genişletmesi 
        full = [NOP_WORD] * HEADER_NOP_COUNT
        for w in words_real:
            full.append(w)
            full.extend([NOP_WORD] * TRAIL_NOP_COUNT)
        return full

    #  tek komut kodlayıcı 
    def _enc(self, op: str, a: List[str], idx_pc: int) -> int:
        # Temel R‑type
        if   op=='ADD': return enc_r(reg(a[0]), reg(a[1]), reg(a[2]), 0,    0    )
        elif op=='SUB': return enc_r(reg(a[0]), reg(a[1]), reg(a[2]), 0,    0x20 )
        elif op=='AND': return enc_r(reg(a[0]), reg(a[1]), reg(a[2]), 7,    0    )
        elif op=='OR' : return enc_r(reg(a[0]), reg(a[1]), reg(a[2]), 6,    0    )
        elif op=='XOR': return enc_r(reg(a[0]), reg(a[1]), reg(a[2]), 4,    0    )
        elif op=='SLL': return enc_r(reg(a[0]), reg(a[1]), reg(a[2]), 1,    0    )
        elif op=='SRL': return enc_r(reg(a[0]), reg(a[1]), reg(a[2]), 5,    0    )
        elif op=='SRA': return enc_r(reg(a[0]), reg(a[1]), reg(a[2]), 5,    0x20 )
        elif op=='SLT': return enc_r(reg(a[0]), reg(a[1]), reg(a[2]), 2,    0    )

        # Temel I‑type
        elif op in ('ADDI','SLTI','XORI','ORI','ANDI'):
            f = {'ADDI':0,'SLTI':2,'XORI':4,'ORI':6,'ANDI':7}[op]
            return enc_i(reg(a[0]), reg(a[1]), imm(a[2]), f, 0x13)

        # Shift immediates
        elif op in ('SLLI','SRLI','SRAI'):
            f3 = 1 if op == 'SLLI' else 5
            f7 = 0 if op != 'SRAI' else 0x20
            sh = imm(a[2]) & 0x1f
            return enc_i(reg(a[0]), reg(a[1]), (f7<<5)|sh, f3, 0x13)

        # LW / JALR
        elif op == 'LW':
            m = re.match(r'(-?0x[\da-fA-F]+|-?\d+)\(([^)]+)\)', a[1])
            if not m: raise ValueError("LW biçimi imm(rs1)")
            return enc_i(reg(a[0]), reg(m.group(2)), imm(m.group(1)), 2, 0x03)
        elif op == 'JALR':
            m = re.match(r'(-?0x[\da-fA-F]+|-?\d+)\(([^)]+)\)', a[1])
            if not m: raise ValueError("JALR biçimi imm(rs1)")
            return enc_i(reg(a[0]), reg(m.group(2)), imm(m.group(1)), 0, 0x67)

        # SW
        elif op == 'SW':
            m = re.match(r'(-?0x[\da-fA-F]+|-?\d+)\(([^)]+)\)', a[1])
            return enc_s(reg(m.group(2)), reg(a[0]), imm(m.group(1)), 2, 0x23)

        # Branch (ofset ×20)
        elif op in ('BEQ','BNE','BLT','BGE'):
            rs1, rs2, label = reg(a[0]), reg(a[1]), a[2]
            if label not in self.labels:
                raise ValueError(f"Etiket yok: {label}")
            delta = (self.labels[label] - idx_pc) * BYTES_PER_REAL
            f = {'BEQ':0,'BNE':1,'BLT':4,'BGE':5}[op]
            return enc_b(rs1, rs2, delta, f, 0x63)

        # JAL (ofset ×20)
        elif op == 'JAL':
            rd, label = reg(a[0]), a[1]
            if label not in self.labels:
                raise ValueError(f"Etiket yok: {label}")
            delta = (self.labels[label] - idx_pc) * BYTES_PER_REAL
            return enc_j(rd, delta, 0x6F)

        # Bit‑Manip R‑type
        elif op=='ANDN':return enc_r(reg(a[0]),reg(a[1]),reg(a[2]),7,0x21,0x21)
        elif op=='BCLR':return enc_r(reg(a[0]),reg(a[1]),reg(a[2]),1,0x27,0x27)
        elif op=='BSET':return enc_r(reg(a[0]),reg(a[1]),reg(a[2]),1,0x2A,0x2A)
        elif op=='ROL' :return enc_r(reg(a[0]),reg(a[1]),reg(a[2]),4,0x29,0x29)
        elif op=='ROR' :return enc_r(reg(a[0]),reg(a[1]),reg(a[2]),5,0x28,0x28)
        elif op=='MAX' :return enc_r(reg(a[0]),reg(a[1]),reg(a[2]),1,0x25,0x25)
        elif op=='MIN' :return enc_r(reg(a[0]),reg(a[1]),reg(a[2]),1,0x26,0x26)
        elif op=='CLZ' :return enc_r(reg(a[0]),reg(a[1]),0,0,0x22,0x22)
        elif op=='CPOP':return enc_r(reg(a[0]),reg(a[1]),0,0,0x23,0x23)
        elif op=='CTZ' :return enc_r(reg(a[0]),reg(a[1]),0,0,0x24,0x24)

        # Bit‑Manip I‑type
        elif op == 'BCLRI':
            imm5 = imm(a[2]) & 0x1f
            return enc_i(reg(a[0]), reg(a[1]), (0x27<<5)|imm5, 1, 0x13)
        elif op == 'BSETI':
            imm5 = imm(a[2]) & 0x1f
            return enc_i(reg(a[0]), reg(a[1]), (0x2A<<5)|imm5, 1, 0x13)
        elif op == 'RORI':
            sh = imm(a[2]) & 0x1f
            return enc_i(reg(a[0]), reg(a[1]), (0x20<<5)|sh, 5, 0x1B)

        else:
            raise ValueError(f"Mnemonik desteklenmiyor: {op}")

#  GUI
def gui_mode() -> None:
    root = tk.Tk()
    root.title("RV32I + B Assembler")
    root.geometry("920x680")

    txt = scrolledtext.ScrolledText(root, font=("Consolas", 11))
    txt.pack(fill='both', expand=True, padx=6, pady=6)

    status = tk.StringVar(value="Assembly kodunu girin / yapıştırın…")
    tk.Label(root, textvariable=status, anchor='w').pack(fill='x')

    # ---------- Assemble ----------
    def assemble_gui() -> None:
        src = txt.get("1.0", 'end').splitlines()
        asm = Assembler()
        try:
            asm.ingest(src)
            words = asm.assemble()
        except SystemExit as e:
            messagebox.showerror("Derleme Hatası", str(e))
            status.set("❌ Derleme hatası")
            return

        fname = filedialog.asksaveasfilename(
            defaultextension=".hex",
            initialfile="imem.hex",
            filetypes=[("HEX", "*.hex"), ("All", "*.*")])
        if not fname:
            return

        with open(fname, 'w', encoding='utf-8') as f:
            for w in words:
                f.write(f"{w:08x}\n")

        status.set(f"✅ {len(words)} kelime {fname} dosyasına yazıldı.")

    # ---------- Simulate ----------
    def simulate_thread() -> None:
        try:
            status.set("⚙️  iVerilog derleniyor…")
            cmd1 = ["iverilog", "-o", "cpu_tb.vvp", "cpu.v", "cpu_tb.v"]
            r = subprocess.run(cmd1, capture_output=True, text=True)
            if r.returncode != 0:
                raise RuntimeError(r.stderr)

            status.set("⚙️  vvp çalışıyor…")
            r2 = subprocess.run(["vvp", "cpu_tb.vvp"], capture_output=True, text=True)
            if r2.returncode != 0:
                raise RuntimeError(r2.stderr)

            status.set("⚙️  GTKWave açılıyor…")
            subprocess.Popen(["gtkwave", "dump.vcd"])
            status.set("✅ Simülasyon tamam, GTKWave açıldı.")
        except Exception as e:
            messagebox.showerror("Simülasyon Hatası", str(e))
            status.set("❌ Simülasyon hatası")

    def simulate_gui() -> None:
        threading.Thread(target=simulate_thread, daemon=True).start()

    # ---------- Buton çubukları ----------
    frame = tk.Frame(root)
    frame.pack(pady=5)

    tk.Button(
        frame, text="Assemble → HEX", command=assemble_gui,
        font=('Helvetica', 12, 'bold')
    ).pack(side='left', padx=6)

    tk.Button(
        frame, text="Simulate → GTKWave", command=simulate_gui,
        font=('Helvetica', 12, 'bold')
    ).pack(side='left', padx=6)

    root.mainloop()

#  Uygulama girişi
if __name__ == '__main__':
    gui_mode()
