import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/exercise.dart';
import '../../services/api_service.dart';

/// Extracts the 11-character (or general) YouTube video ID from supported URLs.
String? extractYouTubeVideoId(String? rawUrl) {
  if (rawUrl == null || rawUrl.trim().isEmpty) return null;
  final uri = Uri.tryParse(rawUrl.trim());
  final scheme = uri?.scheme.toLowerCase();
  if (uri == null ||
      (scheme != 'https' && scheme != 'http') ||
      uri.host.isEmpty) {
    return null;
  }

  final host = uri.host.toLowerCase();
  if (host == 'youtu.be' || host == 'www.youtu.be') {
    return uri.pathSegments.isNotEmpty
        ? _validVideoId(uri.pathSegments.first)
        : null;
  } else if (host == 'youtube.com' || host == 'www.youtube.com') {
    if (uri.path == '/watch') {
      return _validVideoId(uri.queryParameters['v']);
    }
    if (uri.pathSegments.length >= 2 &&
        (uri.pathSegments.first == 'shorts' ||
            uri.pathSegments.first == 'embed')) {
      return _validVideoId(uri.pathSegments[1]);
    }
  }
  return null;
}

String? _validVideoId(String? value) {
  if (value == null || !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(value)) {
    return null;
  }
  return value;
}

class ExerciseDetailScreen extends StatefulWidget {
  const ExerciseDetailScreen({
    super.key,
    required this.exerciseId,
    this.api,
    this.token,
    this.initialExercise,
    this.onLaunchVideo,
  });

  final int exerciseId;
  final ApiService? api;
  final String? token;
  final Exercise? initialExercise;
  final Future<bool> Function(Uri uri)? onLaunchVideo;

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  late Exercise _exercise;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _exercise = widget.initialExercise ??
        Exercise(
          id: widget.exerciseId,
          name: 'Exercise',
          muscleGroup: 'General',
          difficulty: 'Beginner',
          equipment: 'Bodyweight',
          equipmentId: null,
          description: null,
          instructions: null,
        );
    if (widget.api != null && widget.token != null) {
      unawaited(_loadDetail());
    }
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final exercise =
          await widget.api!.getExercise(widget.token!, widget.exerciseId);
      if (!mounted) return;
      setState(() {
        _exercise = exercise;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isLoading = false;
      });
    }
  }

  String _titleCase(String value) {
    if (value.isEmpty) return value;
    return value
        .split(RegExp(r'[_\s]+'))
        .map((part) =>
            part.isEmpty ? part : '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }

  List<String> _instructionSteps() {
    final instructions = _exercise.instructions;
    if (instructions is List<String>) {
      return instructions.where((step) => step.trim().isNotEmpty).toList();
    }
    if (instructions is String) {
      final value = instructions.trim();
      if (value.isEmpty) return [];
      return value
          .split(',')
          .map((step) => step.trim())
          .where((step) => step.isNotEmpty)
          .toList();
    }
    return [];
  }

  Future<void> _openVideo(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || extractYouTubeVideoId(rawUrl) == null) return;

    try {
      final launcher =
          widget.onLaunchVideo ??
          (u) => launchUrl(u, mode: LaunchMode.externalApplication);
      if (await launcher(uri)) return;
    } on PlatformException {
      // The OS may not have an app or browser available to handle the URL.
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open demonstration video.')),
      );
    }
  }

  Widget _buildVideoPreview(
    BuildContext context,
    String videoUrl,
    String videoId,
  ) {
    final theme = Theme.of(context);
    final thumbnailUrl = 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () => _openVideo(videoUrl),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                thumbnailUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: const Center(
                    child: Icon(Icons.ondemand_video_rounded, size: 48),
                  ),
                ),
              ),
              Container(color: Colors.black.withValues(alpha: 0.35)),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.play_arrow_rounded,
                        size: 36,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Watch demonstration',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final steps = _instructionSteps();
    final videoUrl = _exercise.videoUrl;
    final videoId = extractYouTubeVideoId(videoUrl);
    return Scaffold(
      appBar: AppBar(title: const Text('Exercise details')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_isLoading) const LinearProgressIndicator(),
                  if (videoUrl != null && videoId != null) ...[
                    _buildVideoPreview(context, videoUrl, videoId),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    _exercise.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(
                        label: Text(
                          'Muscle: ${_titleCase(_exercise.muscleGroup)}',
                        ),
                      ),
                      Chip(
                        label: Text(
                          'Difficulty: ${_titleCase(_exercise.difficulty)}',
                        ),
                      ),
                      Chip(label: Text('Equipment: ${_exercise.equipment}')),
                    ],
                  ),
                  if (_exercise.description?.isNotEmpty == true) ...[
                    const SizedBox(height: 18),
                    Text(
                      _exercise.description!,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      style: TextThemeError.text(context),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    'Instructions',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 10),
                  if (steps.isEmpty)
                    const Text('No instructions are available for this exercise.')
                  else
                    ...steps.asMap().entries.map(
                          (entry) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 14,
                                    child: Text('${entry.key + 1}',
                                        style: const TextStyle(fontSize: 12)),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(child: Text(entry.value)),
                                ],
                              ),
                            ),
                          ),
                        ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TextThemeError {
  static TextStyle? text(BuildContext context) {
    return Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.error,
        );
  }
}
