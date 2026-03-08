import math

with open("src/alu_operators/div_sqrt/lut_gen.txt", "w") as f:
    print("// Index: Reciprocal", file=f)
    for i in range(1, 256, 4):
        # Center the approximation in the interval
        x0 = 1.0 + (i + 0.5) / 256.0 
        x1 = 1.0 + (i + 1 + 0.5) / 256.0 
        x2 = 1.0 + (i + 2 + 0.5) / 256.0 
        x3 = 1.0 + (i + 3 + 0.5) / 256.0 
        
        # 1/x scaled to 16 bits (0.XXXX format)
        rec_val0 = round(4095 * (1.0 / x0))
        rec_val1 = round(4095 * (1.0 / x1))
        rec_val2 = round(4095 * (1.0 / x2))
        rec_val3 = round(4095 * (1.0 / x3))
        
        print(f"12'h{rec_val0:03X}, 12'h{rec_val1:03X}, 12'h{rec_val2:03X}, 12'h{rec_val3:03X},", file=f)
        
    print("\n// Index: Reciprocal Square Root", file=f)
    for i in range(1, 256, 4):
        # Center the approximation in the interval
        x0 = 1.0 + (i + 0.5) / 256.0 
        x1 = 1.0 + (i + 1 + 0.5) / 256.0 
        x2 = 1.0 + (i + 2 + 0.5) / 256.0 
        x3 = 1.0 + (i + 3 + 0.5) / 256.0 
        
        # 1/sqrt(x) scaled to 16 bits
        rsqrt_val0 = round(4095 * (1.0 / math.sqrt(x0)))
        rsqrt_val1 = round(4095 * (1.0 / math.sqrt(x1)))
        rsqrt_val2 = round(4095 * (1.0 / math.sqrt(x2)))
        rsqrt_val3 = round(4095 * (1.0 / math.sqrt(x3)))
        
        print(f"12'h{rsqrt_val0:03X}, 12'h{rsqrt_val1:03X}, 12'h{rsqrt_val2:03X}, 12'h{rsqrt_val3:03X},", file=f)