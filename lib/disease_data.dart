// lib/disease_data.dart

class DiseaseInfo {
  final String name;
  final String cause;
  final String symptoms;
  final String spread;
  final String treatment;

  const DiseaseInfo({
    required this.name,
    required this.cause,
    required this.symptoms,
    required this.spread,
    required this.treatment,
  });
}

// Database statis informasi penyakit daun mangga
final Map<String, DiseaseInfo> diseaseDatabase = {
  'Algal Leaf Spot': const DiseaseInfo(
    name: 'Algal Leaf Spot',
    cause: 'Caused by the parasitic alga Cephaleuros virescens.',
    symptoms: 'Prominent spots of rust, brown, or gray-green color appear on the leaf surface.',
    spread: 'Algal spores spread through rain splash and wind, especially in very humid conditions.',
    treatment: 'Improve air circulation by pruning overly dense branches. Spray with copper-based fungicides if the infection is severe.',
  ),
  'Anthracnose': const DiseaseInfo(
    name: 'Anthracnose',
    cause: 'Fungal infection caused by Colletotrichum gloeosporioides.',
    symptoms: 'Brown, dark, or black spots on the leaf surface, often spreading and causing the leaf to dry out or develop holes.',
    spread: 'Spreads very quickly in rainy weather or high humidity through spores carried by water and wind.',
    treatment: 'Cut and burn infected leaves/branches. Use broad-spectrum fungicides regularly, especially before the rainy season.',
  ),
  'Gall Midge': const DiseaseInfo(
    name: 'Gall Midge',
    cause: 'Small fly (Procontarinia spp.) that lays eggs inside leaf tissue.',
    symptoms: 'Small swellings (galls/nodes) appear on the leaf like pimples. The leaf may curl and become distorted.',
    spread: 'Spreads through adult flies that fly and search for young leaves (shoots) to lay their eggs.',
    treatment: 'Prune and destroy leaves with galls. Use systemic insecticides when the tree is producing new leaf buds.',
  ),
  'Sooty Mold': const DiseaseInfo(
    name: 'Sooty Mold',
    cause: 'Surface fungus growth that feeds on sweet excretions (honeydew) produced by leaf aphids or whiteflies.',
    symptoms: 'Leaf surfaces covered with a thick black powder layer resembling soot, blocking photosynthesis.',
    spread: 'The fungus itself spreads via wind, but heavily depends on the presence of insect pests (aphids) on the tree.',
    treatment: 'Focus on controlling the insect pests that produce the sweet excretions using insecticides or neem oil. The black soot can be washed off with mild soap water.',
  ),
  'Healthy': const DiseaseInfo(
    name: 'Healthy Leaf',
    cause: '-',
    symptoms: 'Even green color, smooth surface, no spots, swellings, or black layer.',
    spread: '-',
    treatment: 'Maintain the current care. Ensure adequate watering, regular fertilization, and cleanliness around the tree.',
  ),
};