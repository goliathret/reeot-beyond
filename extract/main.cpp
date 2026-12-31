// Takes the suits out of BaseGameplay.pkz

#include <cstdio>

#include "Package/PKPackage.h"
#include "Resource/RZModelFiles.h"

int main(int argc, char** argv) try {
  PKPackage pak = PKPackage();
  pak.ReadFromFile(argv[1]);

  RZModelFiles::Rip(pak, "SpiderManAmazing",
                    {"SpiderManAmazing", "SpiderManAmazing_State03", "SpiderManAmazing_State05",
                     "SpiderManAmazing_State07", "SpiderMan2099"},
                    argv[2]);
  return 0;
} catch (const std::exception& error) {
  std::puts(error.what());
  return 1;
}
