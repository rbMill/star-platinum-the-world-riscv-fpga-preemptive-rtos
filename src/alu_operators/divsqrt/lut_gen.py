""" import math

with open("src/alu_operators/div_sqrt/lut_gen.txt", "w") as f:
    print("// Index: Reciprocal", file=f)
    for i in range(1, 256, 4):
        # Center the approximation in the interval
        x0 = 1.0 + (i + 0.5) / 256.0 
        x1 = 1.0 + (i + 1 + 0.5) / 256.0 
        x2 = 1.0 + (i + 2 + 0.5) / 256.0 
        x3 = 1.0 + (i + 3 + 0.5) / 256.0 
        
        # 1/x scaled to 12 bits (0.XXXX format)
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
        
        print(f"12'h{rsqrt_val0:03X}, 12'h{rsqrt_val1:03X}, 12'h{rsqrt_val2:03X}, 12'h{rsqrt_val3:03X},", file=f) """

"""from decimal import Decimal, ROUND_HALF_EVEN, getcontext

# Set precision high enough to ensure accurate rounding
getcontext().prec = 20

def generate_lookup_table():
    lookup_table = {}
    
    # Iterate through all possible 8-bit inputs (0 to 255)
    for i in range(256):
        # Concatenate '0.1' with the 8-bit input
        # Binary: 0.1 followed by 8 bits = 0.1bbbbbbbb (binary)
        # Decimal value of 0.1bbbbbbbb = 0.5 + (i / 2^9)
        input_val = Decimal('0.5') + (Decimal(i) / Decimal('512'))
        
        # Calculate reciprocal
        reciprocal = Decimal('1') / input_val
        
        # We need a 12-bit fixed point representation (2 integer, 10 fractional)
        # Multiply by 2^10 to move the binary point
        scaled = reciprocal * (2**10)
        
        # Round to nearest even
        rounded = scaled.to_integral_value(rounding=ROUND_HALF_EVEN)
        
        # Convert to hexadecimal, stripping the '0x' prefix and padding
        # The result must fit in 12 bits (3 hex digits)
        hex_output = f"{int(rounded):03X}"
        lookup_table[f"{i:08b}"] = f"12'h{hex_output}"
        
    return lookup_table

with open("src/alu_operators/divsqrt/lut_gen.txt", "w") as f:
    # Generate and print first 10 entries as a sample
    table = generate_lookup_table()
    print("Hex")
    print("----------------------------")
    for binary_in, hex_out in list(table.items())[:256]:
        print(f"{hex_out},", file=f)
"""

from decimal import Decimal, ROUND_HALF_EVEN, getcontext

# Set precision to handle the division accurately before rounding
getcontext().prec = 20

def generate_formatted_lookup_table():
    hex_outputs = []
    
    # Iterate through all 8-bit inputs (0-255)
    for i in range(256):
        # Input: 0.1 concatenated with 8-bit i
        # Binary: 0.100000000 + (i / 2^9)
        # Decimal value = 0.5 + (i / 512)
        input_val = Decimal('0.5') + (Decimal(i) / Decimal('512'))
        
        # Calculate reciprocal
        reciprocal = Decimal('1') / input_val
        
        # Scale to 12-bit fixed point (2 integer bits, 10 fractional bits)
        # We multiply by 2^10 to move the binary point
        scaled = reciprocal * (2**10)
        
        # Round using Round-Half-To-Even (Banker's Rounding)
        rounded = scaled.to_integral_value(rounding=ROUND_HALF_EVEN)
        
        # Format as 3-digit hex (12 bits)
        hex_outputs.append(f"12'h{int(rounded):03X}")
        
    # Group into lines of 4
    for i in range(0, len(hex_outputs), 4):
        line = ", ".join(hex_outputs[i:i+4]) + ","
        print(line, file=f)

# FOR [ 0.5, 1.0 )
def generate_rsqrt1_lookup_table():
    hex_outputs = []
    
    # Iterate through all 7-bit inputs (0-255)
    for i in range(128):
        # Input: Concatenation of 0.1 and 7-bit i
        # Binary: 0.1bbbbbbbb = 0.5 + (i / 256)
        input_val = Decimal('0.5') + (Decimal(i) / Decimal('256'))
        
        # Calculate reciprocal square root
        # We use the decimal sqrt() method
        rsqrt = Decimal('1') / input_val.sqrt()
        
        # Scale to 12-bit fixed point (2 integer bits, 10 fractional bits)
        # Multiply by 2^10 to move the binary point
        scaled = rsqrt * (2**10)
        
        # Round using Round-Half-To-Even (Banker's Rounding)
        rounded = scaled.to_integral_value(rounding=ROUND_HALF_EVEN)
        
        # Format as 3-digit hex (12 bits)
        hex_outputs.append(f"12'h{int(rounded):03X}")
        
    # Print the table with 4 outputs per line
    for i in range(0, len(hex_outputs), 4):
        print(", ".join(hex_outputs[i:i+4]) + ",", file=f)

# FOR [ 1.0, 2.0 )
def generate_rsqrt2_lookup_table():
    hex_outputs = []
    
    # Iterate through all 7-bit inputs (0-255)
    for i in range(128):
        # Input: Concatenation of 0.1 and 7-bit i
        # Binary: 1.bbbbbbbb = 1.0 + (i / 128)
        input_val = Decimal('1.0') + (Decimal(i) / Decimal('128'))
        
        # Calculate reciprocal square root
        # We use the decimal sqrt() method
        rsqrt = Decimal('1') / input_val.sqrt()
        
        # Scale to 12-bit fixed point (2 integer bits, 10 fractional bits)
        # Multiply by 2^10 to move the binary point
        scaled = rsqrt * (2**10)
        
        # Round using Round-Half-To-Even (Banker's Rounding)
        rounded = scaled.to_integral_value(rounding=ROUND_HALF_EVEN)
        
        # Format as 3-digit hex (12 bits)
        hex_outputs.append(f"12'h{int(rounded):03X}")
        
    # Print the table with 4 outputs per line
    for i in range(0, len(hex_outputs), 4):
        print(", ".join(hex_outputs[i:i+4]) + ",", file=f)

# Generate the table

with open("src/alu_operators/divsqrt/lut_gen.txt", "w") as f:
    print("RDIV", file=f)
    generate_formatted_lookup_table()
    print("\nRSQRT1", file=f)
    generate_rsqrt1_lookup_table()
    print("\nRSQRT2", file=f)
    generate_rsqrt2_lookup_table()

# from decimal import Decimal, ROUND_HALF_EVEN, getcontext

# # Set precision to handle the division accurately before rounding
# getcontext().prec = 20

# def generate_formatted_lookup_table():
#     hex_outputs = []
    
#     # Iterate through all 8-bit inputs (0-255)
#     for i in range(256):
#         # Input: 1.X concatenated with 8-bit i
#         # Binary: 1.00000000 + (i / 2^8)
#         # Decimal value = 1.0 + (i / 256)
#         input_val = Decimal('1.0') + (Decimal(i) / Decimal('256'))
        
#         # Calculate reciprocal
#         reciprocal = Decimal('1') / input_val
        
#         # Scale to 12-bit fixed point (2 integer bits, 10 fractional bits)
#         # We multiply by 2^11 to move the binary point
#         scaled = reciprocal * (2**11)
        
#         # Round using Round-Half-To-Even (Banker's Rounding)
#         rounded = scaled.to_integral_value(rounding=ROUND_HALF_EVEN)
        
#         # Format as 3-digit hex (12 bits)
#         hex_outputs.append(f"12'h{int(rounded):03X}")
        
#     # Group into lines of 4
#     for i in range(0, len(hex_outputs), 4):
#         line = ", ".join(hex_outputs[i:i+4]) + ","
#         print(line, file=f)

# # FOR [ 0.5, 1.0 )
# def generate_rsqrt1_lookup_table():
#     hex_outputs = []
    
#     # Iterate through all 7-bit inputs (0-255)
#     for i in range(128):
#         # Input: Concatenation of 0.1 and 7-bit i
#         # Binary: 0.1bbbbbbbb = 0.5 + (i / 256)
#         input_val = Decimal('0.5') + (Decimal(i) / Decimal('256'))
        
#         # Calculate reciprocal square root
#         # We use the decimal sqrt() method
#         rsqrt = Decimal('1') / input_val.sqrt()
        
#         # Scale to 12-bit fixed point (2 integer bits, 10 fractional bits)
#         # Multiply by 2^11 to move the binary point
#         scaled = rsqrt * (2**11)
        
#         # Round using Round-Half-To-Even (Banker's Rounding)
#         rounded = scaled.to_integral_value(rounding=ROUND_HALF_EVEN)
        
#         # Format as 3-digit hex (12 bits)
#         hex_outputs.append(f"12'h{int(rounded):03X}")
        
#     # Print the table with 4 outputs per line
#     for i in range(0, len(hex_outputs), 4):
#         print(", ".join(hex_outputs[i:i+4]) + ",", file=f)

# # FOR [ 1.0, 2.0 )
# def generate_rsqrt2_lookup_table():
#     hex_outputs = []
    
#     # Iterate through all 7-bit inputs (0-255)
#     for i in range(128):
#         # Input: Concatenation of 0.1 and 7-bit i
#         # Binary: 1.bbbbbbbb = 1.0 + (i / 128)
#         input_val = Decimal('1.0') + (Decimal(i) / Decimal('128'))
        
#         # Calculate reciprocal square root
#         # We use the decimal sqrt() method
#         rsqrt = Decimal('1') / input_val.sqrt()
        
#         # Scale to 12-bit fixed point (2 integer bits, 10 fractional bits)
#         # Multiply by 2^11 to move the binary point
#         scaled = rsqrt * (2**11)
        
#         # Round using Round-Half-To-Even (Banker's Rounding)
#         rounded = scaled.to_integral_value(rounding=ROUND_HALF_EVEN)
        
#         # Format as 3-digit hex (12 bits)
#         hex_outputs.append(f"12'h{int(rounded):03X}")
        
#     # Print the table with 4 outputs per line
#     for i in range(0, len(hex_outputs), 4):
#         print(", ".join(hex_outputs[i:i+4]) + ",", file=f)

# # Generate the table

# with open("src/alu_operators/divsqrt/lut_gen.txt", "w") as f:
    print("RDIV", file=f)
    generate_formatted_lookup_table()
    print("\nRSQRT1", file=f)
    generate_rsqrt1_lookup_table()
    print("\nRSQRT2", file=f)
    generate_rsqrt2_lookup_table()