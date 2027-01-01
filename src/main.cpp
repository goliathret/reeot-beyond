// Makes reeot_beyond.pkz from the files of the mod and assets/

#include <cstdio>
#include <filesystem>

#include "Resource/RZBinaryData.h"
#include "Resource/RZModelFiles.h"
#include "Resource/RZTexture.h"

using namespace PKChunkBuilders;
namespace fs = std::filesystem;

int main(int argc, char** argv) try {
  const std::string files = argv[1];
  const std::string assets = argv[2];

  // Without models the suits are made from those of the game
  const bool has_models = fs::exists(assets + "/skeleton.chunk");
  if (has_models) {
    // The new PBP takes the place of the one from the game
    const auto replace = fs::copy_options::overwrite_existing;
    fs::copy(files + "/models", assets, fs::copy_options::recursive | replace);
    // Torn, it has other colors but the same model
    for (const std::string state : {"State03", "State05"}) {
      const std::string model = assets + "/SpiderManAmazing";
      const std::string maps = assets + "/textures/SMA_SMAmazing";
      fs::copy_file(model + "/SpiderManAmazing.glb",
                    model + "_" + state + "/SpiderManAmazing_" + state + ".glb", replace);
      fs::copy_file(maps + "State00_N.dds", maps + state + "_N.dds", replace);
      fs::copy_file(maps + "State00_S.dds", maps + state + "_S.dds", replace);
    }
  }

  PKPackage pak = PKPackage();
  pak.insert(PackageRoot(0, "reeot_beyond", "reeot_pack"));

  for (const CMChunk& texture : RZModelFiles::LoadTextures(assets)) {
    Library(pak, Gen_TextureLibrary).insert(texture);
  }
  for (const char* name : {"Gallery_AltSuit_SelectionPBP_DA", "Gallery_AltSuit_SelectionMBO_DA",
                           "SM99_SpidermanWingsMBO_D"}) {
    const RZTexture texture = RZTexture::FromFile(files + "/textures/" + name + ".png");
    Library(pak, Gen_TextureLibrary).insert(texture.Build());
  }

  if (has_models) {
    for (const CMChunk& model : RZModelFiles::LoadModels(assets)) {
      Library(pak, Gen_GeometryLibrary).insert(model);
    }
    Library(pak, Gen_HierarchyLibrary).insert(RZModelFiles::LoadSkeleton(assets));
  }

  Library(pak, Gen_BinaryDataLibrary)
      .insert(RZBinaryData::FromFile(files, "shaders/comic.hlsl").Build());

  Link(pak);
  pak.WriteToFile(argv[3], true);
  return 0;
} catch (const std::exception& error) {
  std::puts(error.what());
  return 1;
}
