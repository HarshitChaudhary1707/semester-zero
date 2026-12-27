from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[1]
VISUALS = ROOT / "game/scripts/world_visuals.gd"
STREET = ROOT / "game/scripts/street.gd"
DISTRICTS = ROOT / "game/scripts/districts.gd"


class WorldVisualsStaticTests(unittest.TestCase):
    def test_world_visuals_exposes_tunable_generation_controls(self):
        source = VISUALS.read_text()
        for setting in (
            "ROCK_GRID_X", "ROCK_GRID_Z", "ROCK_DISPLACEMENT",
            "CRACK_DEPTH", "TREE_BRANCH_DEPTH", "TREE_BRANCH_ANGLE",
            "LEAF_ALPHA_CUTOFF", "TEXTURE_SIZE", "SHADOW_BLUR",
        ):
            with self.subTest(setting=setting):
                self.assertIn(setting, source)

    def test_rock_mesh_uses_vertex_displacement_and_procedural_maps(self):
        source = VISUALS.read_text()
        self.assertIn("texture(height_map, UV)", source)
        self.assertIn("VERTEX.y", source)
        self.assertIn("normal_texture", source)
        self.assertIn("roughness_texture", source)
        self.assertIn("moss", source.lower())

    def test_trees_are_recursive_and_leaf_cards_are_alpha_cutouts(self):
        source = VISUALS.read_text()
        self.assertIn("func _grow_branch", source)
        self.assertIn("_grow_branch(", source)
        self.assertIn("TRANSPARENCY_ALPHA_SCISSOR", source)
        self.assertIn("CULL_DISABLED", source)

    def test_existing_tree_creation_routes_through_visual_generator(self):
        source = STREET.read_text()
        self.assertIn("Visuals.new()", source)
        self.assertIn("visuals.create_tree", source)
        self.assertIn("world.visuals.create_rock_outcrop", DISTRICTS.read_text())

    def test_compatibility_renderer_gets_soft_shadow_tuning(self):
        source = STREET.read_text()
        self.assertIn("shadow_blur", source)
        self.assertIn("shadow_bias", source)
        self.assertIn("shadow_normal_bias", source)


if __name__ == "__main__":
    unittest.main(verbosity=2)
