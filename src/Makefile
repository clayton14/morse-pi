#***************************************
# * PROJECT:     rp2040 Telegraph Key
# * 
#* NAME:        Clayton Easley
#* 
#* CLASS:       EECE.2170
#*  
#* DATE:        2026-12-10
#* 
#****************************************/


TARGET = firmware
CPU = cortex-m0plus
DEBUG = -g
OBJDIR = build
TARGET = firmware
# Original 
#OBJS = boot2.o startup.o main.o init.o hw6.o
#OBJS = boot2.o startup.o main.o init.o hw5.o #HW 5
OBJS = boot2.o startup.o main.o init.o project.o 

#https://stackoverflow.com/questions/1322643/makefile-how-to-add-a-prefix-to-the-basename
OBJS := $(addprefix $(OBJDIR)/,$(OBJS))

all: $(TARGET).elf

$(OBJDIR):
	mkdir -p $(OBJDIR)

$(OBJDIR)/%.o: %.s | $(OBJDIR)
	arm-none-eabi-as $(DEBUG) -mcpu=$(CPU) -mthumb -o $@ $<

$(OBJDIR)/%.o: %.S | $(OBJDIR)
	arm-none-eabi-gcc -x assembler-with-cpp $(DEBUG) -mcpu=$(CPU) -mthumb -c -o $@ $<

$(TARGET).elf: $(OBJS) linker.ld
	arm-none-eabi-gcc -nostdlib -nostartfiles -T linker.ld \
	-mcpu=$(CPU) -mthumb -Wl,-Map=$(TARGET).map \
	-o $@ $(OBJS)

bin: $(TARGET).elf
	arm-none-eabi-objcopy -O binary $(TARGET).elf $(TARGET).bin

uf2: $(TARGET).elf
	if [ ! -d elf2uf2/.git ]; then git clone https://github.com/rej696/elf2uf2.git; fi
	if [ ! -f elf2uf2/elf2uf2 ]; then g++ -o elf2uf2/elf2uf2 elf2uf2/main.cpp; fi
	elf2uf2/elf2uf2 $(TARGET).elf $(TARGET).uf2
	

lst: $(TARGET).elf
	arm-none-eabi-objdump -d $(TARGET).elf > $(TARGET).lst

clean:
	rm -f *.o *.elf *.bin *.uf2 *.map *.lst *~
	rm -rf $(OBJDIR)
	rm -rf elf2uf2
