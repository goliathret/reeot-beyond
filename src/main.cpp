// Makes reeot_beyond.pkz from the files of the mod, and from assets/ when it is given

#include <algorithm>
#include <cstdio>
#include <filesystem>

#include "Resource/RZBinaryData.h"
#include "Resource/RZModelFiles.h"
#include "Resource/RZTexture.h"

using namespace PKChunkBuilders;
namespace fs = std::filesystem;

// The suits of the game in assets/, with the new PBP in place of its one
void AddSuits(PKPackage& pak, const std::string& models, const std::string& assets) {
  const auto replace = fs::copy_options::overwrite_existing;
  fs::copy(models, assets, fs::copy_options::recursive | replace);
  // Torn, it has other colors but the same model
  for (const std::string state : {"State03", "State05"}) {
    const std::string model = assets + "/SpiderManAmazing";
    const std::string maps = assets + "/textures/SMA_SMAmazing";
    fs::copy_file(model + "/SpiderManAmazing.glb",
                  model + "_" + state + "/SpiderManAmazing_" + state + ".glb", replace);
    fs::copy_file(maps + "State00_N.dds", maps + state + "_N.dds", replace);
    fs::copy_file(maps + "State00_S.dds", maps + state + "_S.dds", replace);
  }

  for (const CMChunk& texture : RZModelFiles::LoadTextures(assets)) {
    Library(pak, Gen_TextureLibrary).insert(texture);
  }
  for (const CMChunk& model : RZModelFiles::LoadModels(assets)) {
    Library(pak, Gen_GeometryLibrary).insert(model);
  }
  Library(pak, Gen_HierarchyLibrary).insert(RZModelFiles::LoadSkeleton(assets));
}

// The new PBP as files that the game builds a suit from
void AddFiles(PKPackage& pak, const std::string& models) {
  for (const std::string state : {"00", "03", "05"}) {
    const std::string colors = models + "/textures/SMA_SMAmazingState" + state + "_D.dds";
    Library(pak, Gen_TextureLibrary).insert(RZTexture::FromFile(colors).Build());

    RZBinaryData model = RZBinaryData::FromFile(models, "SpiderManAmazing/SpiderManAmazing.glb");
    model.name = "models/PBP_" + state + ".glb";
    // Each state needs a material of its own for its colors
    const std::string from = "SMA_State_00", to = "SMA_State_" + state;
    for (auto at = model.data.begin();
         (at = std::search(at, model.data.end(), from.begin(), from.end())) != model.data.end();) {
      at = std::copy(to.begin(), to.end(), at);
    }
    Library(pak, Gen_BinaryDataLibrary).insert(model.Build());
  }
}

int main(int argc, char** argv) try {
  const std::string files = argv[1];

  PKPackage pak = PKPackage();
  pak.insert(PackageRoot(0, "reeot_beyond", "reeot_pack"));

  if (argc > 3) {
    AddSuits(pak, files + "/models", argv[2]);
  } else {
    AddFiles(pak, files + "/models");
  }
  for (const char* name : {"Gallery_AltSuit_SelectionPBP_DA", "Gallery_AltSuit_SelectionMBO_DA",
                           "SM99_SpidermanWingsMBO_D"}) {
    const RZTexture texture = RZTexture::FromFile(files + "/textures/" + name + ".png");
    Library(pak, Gen_TextureLibrary).insert(texture.Build());
  }
  Library(pak, Gen_BinaryDataLibrary)
      .insert(RZBinaryData::FromFile(files, "shaders/comic.hlsl").Build());

  Link(pak);
  pak.WriteToFile(argv[argc - 1], true);
  return 0;
} catch (const std::exception& error) {
  std::puts(error.what());
  return 1;
}
