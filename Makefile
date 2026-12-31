# DART: build and test. Run "make" for the list of targets.
SIZE  ?= 256
RUNS  ?= 10
BOARD ?=
DEST  ?= dart_$(SIZE)

ifeq ($(filter $(SIZE),256 512 1024),)
$(error SIZE must be 256, 512 or 1024 (got '$(SIZE)'))
endif

SHELL := /bin/bash
D     := cmt_$(SIZE)_300
S     := scripts
ADF   := $(D)/aie/build/libadf.a
XO    := $(D)/pl/w/dma_hls.xo
XSA   := $(D)/link/dart.xsa
APP   := $(D)/app_linux/build/dart_linux.elf
BOOT  := $(D)/linux_boot/BOOT.BIN
BMELF := $(D)/app/build/dart_app_component.elf

.PHONY: help platform pack-platform check-env csim aie aiesim hls link app boot all deploy run baremetal clean
.DELETE_ON_ERROR:

help:
	@echo "usage: make <target> [SIZE=256|512|1024]     (now: SIZE=$(SIZE))"
	@echo
	@echo "  platform    download the TE0950 platform into platform/"
	@echo "  check-env   check the tools and paths of settings.sh"
	@echo "Tests without a board:"
	@echo "  csim        C simulation of the PL data mover"
	@echo "  aiesim      compile the AIE graph, simulate it, check C"
	@echo "Test on the board (PetaLinux):"
	@echo "  all         build BOOT.BIN and the Linux test program"
	@echo "  deploy      copy the test program to the board     BOARD=root@<ip>"
	@echo "  run         run it there RUNS times (now: $(RUNS))      BOARD=root@<ip>"
	@echo "Single steps:  aie  hls  link  app  boot"
	@echo "Other:         baremetal (SD image without Linux)  clean"

platform:
	@$(S)/platform.sh get

# For maintainers: makes the release files from the platform in PLATFORM.
pack-platform:
	@$(S)/platform.sh pack

check-env:
	@$(S)/check_env.sh

csim:
	@$(S)/hls.sh $(SIZE) csim

aie: $(ADF)
$(ADF): $(addprefix $(D)/aie/,graph.cpp graph.h kernels.h matmult.cc aiecompiler.cfg)
	@$(S)/aie.sh $(SIZE)

aiesim: $(ADF)
	@$(S)/aiesim.sh $(SIZE)

hls: $(XO)
$(XO): $(D)/pl/dma_hls.cpp $(wildcard $(D)/pl/*.h) $(D)/pl/hls_config.cfg
	@$(S)/hls.sh $(SIZE) build

link: $(XSA)
$(XSA): $(ADF) $(XO) $(D)/link/link.cfg
	@$(S)/link.sh $(SIZE)

app: $(ADF)
	@. $(S)/common.sh && $(MAKE) -C $(D)/app_linux VITIS="$$VITIS_AIE" \
	  XAIE="$$VITIS_HW/data/embeddedsw/XilinxProcessorIPLib/drivers/aienginev2_v3_6/src"

boot: $(BOOT)
$(BOOT): $(XSA) $(D)/linux_boot/boot_linux.bif
	@$(S)/boot.sh $(SIZE) linux

all: boot app
	@echo
	@echo "Boot image:   $(BOOT)"
	@echo "Test program: $(APP) and $(dir $(APP))aie_work/"
	@echo "Next: copy BOOT.BIN to the SD card, boot the board, then make deploy and make run (see README)"

deploy:
	@[ -n "$(BOARD)" ] || { echo "usage: make deploy SIZE=$(SIZE) BOARD=root@<ip>"; exit 1; }
	@[ -f $(APP) ] || { echo "$(APP) not built: run make all SIZE=$(SIZE) first"; exit 1; }
	ssh $(BOARD) "rm -rf $(DEST)/aie_work && mkdir -p $(DEST)"
	scp -r $(APP) $(dir $(APP))aie_work $(S)/run_board.sh $(BOARD):$(DEST)/

run:
	@[ -n "$(BOARD)" ] || { echo "usage: make run SIZE=$(SIZE) BOARD=root@<ip>"; exit 1; }
	ssh $(BOARD) "sh $(DEST)/run_board.sh $(RUNS)"

baremetal: $(XSA)
	@. $(S)/common.sh && $(MAKE) -C $(D)/app VITIS="$$VITIS_AIE" $${BSP:+BSP="$$BSP"}
	@$(S)/boot.sh $(SIZE) baremetal

clean:
	rm -rf $(D)/aie/{build,data,aiesim_out} $(D)/pl/{w,build} $(D)/app/build $(D)/app_linux/build $(D)/timing_fix
	rm -rf $(D)/package/{package,package.build,boot_linux.bif} $(D)/linux_boot/BOOT.BIN
	find $(D)/link -mindepth 1 ! -name link.cfg -delete
