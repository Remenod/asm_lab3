ASM = nasm
LD = ld

SRC = lab3.asm
BUILD_DIR = build
OBJ = $(BUILD_DIR)/lab3.o
BIN = $(BUILD_DIR)/lab3

all: $(BIN)

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

$(OBJ): $(SRC) | $(BUILD_DIR)
	$(ASM) -f elf64 $(SRC) -o $(OBJ)

$(BIN): $(OBJ)
	$(LD) $(OBJ) -o $(BIN)

run: $(BIN)
	./$(BIN)

test: $(BIN)
	bash lab3test.sh ./$(BIN)

clean:
	rm -rf $(BUILD_DIR)

.PHONY: all run test clean
