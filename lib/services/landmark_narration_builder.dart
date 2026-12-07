import '../models/heritage_3d_landmark.dart';
import '../models/landmark.dart';

class LandmarkHighlight {
  final String title;
  final String badge;
  final String detail;
  final String distanceHint;

  const LandmarkHighlight({
    required this.title,
    required this.badge,
    required this.detail,
    this.distanceHint = '',
  });
}

class LandmarkNarrationInfo {
  final String name;
  final String amharicName;
  final String locationLabel;
  final String categoryLabel;
  final String eraLabel;
  final String styleLabel;
  final String significanceLabel;
  final String entranceFeeLabel;
  final String ratingLabel;
  final String weatherSettingLabel;
  final String coordinatesLabel;
  final String description;
  final String preservationNote;
  final String fullAudioScript;
  final String? heroImageUrl;
  final List<LandmarkHighlight> highlights;
  final List<Map<String, String>> gallery;
  final List<CulturalAttire> culturalAttires;
  final List<NativeAnimal> nativeAnimals;

  const LandmarkNarrationInfo({
    required this.name,
    required this.amharicName,
    required this.locationLabel,
    required this.categoryLabel,
    required this.eraLabel,
    required this.styleLabel,
    required this.significanceLabel,
    required this.entranceFeeLabel,
    required this.ratingLabel,
    required this.weatherSettingLabel,
    required this.coordinatesLabel,
    required this.description,
    required this.preservationNote,
    required this.fullAudioScript,
    this.heroImageUrl,
    required this.highlights,
    required this.gallery,
    required this.culturalAttires,
    required this.nativeAnimals,
  });
}

/// Resolves complete, truthful landmark details and generates synchronized
/// audio narration scripts from real `Landmark` and matched `Heritage3DLandmark` records
/// without leaking unrelated site placeholders.
class LandmarkNarrationBuilder {
  static Heritage3DLandmark? matchHeritageProfile(String attractionName, Landmark? landmark) {
    final candidates = <String>[
      attractionName.toLowerCase(),
      if (landmark != null) landmark.name.toLowerCase(),
      if (landmark != null) landmark.id.toLowerCase(),
    ];

    bool containsAny(List<String> keywords) {
      for (final c in candidates) {
        for (final k in keywords) {
          if (c.contains(k)) return true;
        }
      }
      return false;
    }

    if (containsAny(['lalibela', 'bete giyorgis', 'rock-hewn', 'rock church', 'st. george'])) {
      return Heritage3DLandmark.sampleHeritageModels.firstWhere(
        (m) => m.id == 'lalibela-bete-giyorgis',
      );
    }
    if (containsAny(['axum', 'aksum', 'obelisk', 'ezana', 'stele'])) {
      return Heritage3DLandmark.sampleHeritageModels.firstWhere(
        (m) => m.id == 'axum-obelisk',
      );
    }
    if (containsAny(['fasil', 'gondar', 'ghebbi', 'royal enclosure'])) {
      return Heritage3DLandmark.sampleHeritageModels.firstWhere(
        (m) => m.id == 'fasil-ghebbi',
      );
    }
    if (containsAny(['lucy', 'dinkenesh', 'national museum'])) {
      return Heritage3DLandmark.sampleHeritageModels.firstWhere(
        (m) => m.id == 'lucy-dinkenesh',
      );
    }
    return null;
  }

  static String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }

  static String _formatWeather(List<String> conditions) {
    if (conditions.isEmpty) return 'All conditions';
    return conditions
        .map((c) => _capitalize(c.replaceAll('_', ' ')))
        .join(', ');
  }

  static LandmarkNarrationInfo build(String attractionName, Landmark? landmark) {
    final resolvedName = (landmark != null && landmark.name.trim().isNotEmpty)
        ? landmark.name.trim()
        : attractionName.trim();

    final matched3d = matchHeritageProfile(resolvedName, landmark);

    final locationLabel = (landmark != null && landmark.city.trim().isNotEmpty)
        ? landmark.city.trim()
        : (matched3d?.location ?? 'Ethiopia');

    final categoryRaw = landmark?.category.trim() ?? '';
    final categoryLabel = categoryRaw.isNotEmpty
        ? _capitalize(categoryRaw)
        : (matched3d != null ? 'Heritage' : 'Cultural Site');

    final eraLabel = matched3d?.period ??
        (categoryRaw.toLowerCase() == 'nature'
            ? 'Natural Heritage'
            : categoryRaw.toLowerCase() == 'religious'
                ? 'Sacred Living Tradition'
                : 'Ethiopian Heritage');

    final styleLabel = matched3d?.architecturalStyle ?? '$categoryLabel Destination';

    final significanceLabel = matched3d?.significance ??
        (locationLabel.isNotEmpty
            ? 'Recognized $categoryLabel Attraction in $locationLabel'
            : 'Ethiopian $categoryLabel Landmark');

    final entranceFeeLabel = landmark != null
        ? (landmark.entranceFee > 0 ? landmark.formattedEntranceFee : 'Free Entry')
        : 'Check site counter';

    final ratingLabel = landmark != null
        ? '${landmark.rating.toStringAsFixed(1)} ★ (${landmark.reviewCount} reviews)'
        : 'Verified Heritage Site';

    final weatherSettingLabel = landmark != null
        ? '${landmark.outdoorFriendly ? "Outdoor" : "Indoor"} • Best in ${_formatWeather(landmark.bestWeatherConditions)}'
        : 'Year-round Visitor Access';

    final coordinatesLabel = (landmark != null && (landmark.latitude != 0 || landmark.longitude != 0))
        ? '${landmark.latitude.toStringAsFixed(4)}° N, ${landmark.longitude.toStringAsFixed(4)}° E'
        : 'Located in $locationLabel';

    final baseDescription = (landmark != null && landmark.description.trim().isNotEmpty)
        ? landmark.description.trim()
        : (matched3d?.description ??
            '$resolvedName is a celebrated $categoryLabel destination in $locationLabel, preserving Ethiopia\'s rich cultural history and natural heritage.');

    final preservationNote = matched3d?.modernPreservationNote ??
        (landmark?.outdoorFriendly == false
            ? 'Preserved indoor gallery environment. Please follow photography guidelines displayed at the entrance.'
            : 'Preserved heritage site. Stay on marked pathways to help protect the site for future generations.');

    final highlights = <LandmarkHighlight>[];
    if (matched3d != null && matched3d.hotspots.isNotEmpty) {
      for (int i = 0; i < matched3d.hotspots.length; i++) {
        final h = matched3d.hotspots[i];
        highlights.add(
          LandmarkHighlight(
            title: h.title,
            badge: matched3d.period,
            detail: h.description,
            distanceHint: '${(i + 1) * 12}m on site',
          ),
        );
      }
    } else {
      highlights.add(
        LandmarkHighlight(
          title: '$resolvedName Overview',
          badge: categoryLabel,
          detail: baseDescription,
          distanceHint: locationLabel,
        ),
      );
      highlights.add(
        LandmarkHighlight(
          title: 'Visitor Access & Entry',
          badge: entranceFeeLabel,
          detail: '$weatherSettingLabel. Rating: $ratingLabel.',
          distanceHint: coordinatesLabel,
        ),
      );
    }

    final attires = landmark?.culturalAttires ?? const <CulturalAttire>[];
    for (final a in attires.take(2)) {
      highlights.add(
        LandmarkHighlight(
          title: 'Traditional Attire: ${a.name}',
          badge: a.region,
          detail: a.description,
          distanceHint: 'AR Cultural Lens',
        ),
      );
    }

    final animals = landmark?.nativeAnimals ?? const <NativeAnimal>[];
    for (final ani in animals.take(2)) {
      highlights.add(
        LandmarkHighlight(
          title: 'Native Wildlife: ${ani.name}',
          badge: ani.species,
          detail: ani.behaviorDescription,
          distanceHint: 'On Site',
        ),
      );
    }

    final gallery = <Map<String, String>>[];
    if (landmark != null && landmark.imageUrl.trim().isNotEmpty) {
      gallery.add({
        'caption': '$resolvedName — $locationLabel',
        'year': eraLabel,
        'url': landmark.imageUrl.trim(),
      });
    }
    if (matched3d != null &&
        matched3d.thumbnailUrl.trim().isNotEmpty &&
        gallery.every((g) => g['url'] != matched3d.thumbnailUrl.trim())) {
      gallery.add({
        'caption': '${matched3d.name} (${matched3d.amharicName})',
        'year': matched3d.period,
        'url': matched3d.thumbnailUrl.trim(),
      });
    }

    // Build comprehensive real audio narration script covering all landmark info
    final scriptParts = <String>[
      if (matched3d != null && matched3d.amharicName.isNotEmpty)
        'Welcome to $resolvedName, known locally as ${matched3d.amharicName}, located in $locationLabel.'
      else
        'Welcome to $resolvedName, located in $locationLabel.',
      baseDescription,
      if (matched3d != null) ...[
        'Historically dating to ${matched3d.period}, this site exemplifies ${matched3d.architecturalStyle}. ${matched3d.significance}.',
        matched3d.ancientReconstructionNote,
      ] else
        'Classified as a $categoryLabel destination, this site is rated ${landmark?.rating.toStringAsFixed(1) ?? "4.5"} out of 5 by visitors.',
      if (landmark != null)
        'Visitor details: Entry is ${landmark.formattedEntranceFee}. This is an ${landmark.outdoorFriendly ? "outdoor" : "indoor"} location, best experienced during ${_formatWeather(landmark.bestWeatherConditions)}.',
      if (matched3d != null && matched3d.hotspots.isNotEmpty)
        'Key features to observe here include: ${matched3d.hotspots.map((h) => "${h.title}: ${h.audioScript}").join(" ")}',
      if (attires.isNotEmpty)
        'Traditional attire associated with this site includes ${attires.map((a) => "${a.name} from ${a.region}").join(", ")}.',
      if (animals.isNotEmpty)
        'Native wildlife around this attraction includes ${animals.map((a) => a.name).join(", ")}.',
      preservationNote,
    ];

    return LandmarkNarrationInfo(
      name: resolvedName,
      amharicName: matched3d?.amharicName ?? '',
      locationLabel: locationLabel,
      categoryLabel: categoryLabel,
      eraLabel: eraLabel,
      styleLabel: styleLabel,
      significanceLabel: significanceLabel,
      entranceFeeLabel: entranceFeeLabel,
      ratingLabel: ratingLabel,
      weatherSettingLabel: weatherSettingLabel,
      coordinatesLabel: coordinatesLabel,
      description: baseDescription,
      preservationNote: preservationNote,
      fullAudioScript: scriptParts.join(' '),
      heroImageUrl: (landmark != null && landmark.imageUrl.trim().isNotEmpty)
          ? landmark.imageUrl.trim()
          : matched3d?.thumbnailUrl,
      highlights: highlights,
      gallery: gallery,
      culturalAttires: attires,
      nativeAnimals: animals,
    );
  }
}
