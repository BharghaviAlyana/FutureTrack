import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/user_roadmap_service.dart';
import '../firebase_config.dart';
import '../services/database_service.dart';

class ModuleDetailScreen extends StatefulWidget {
  final String uid;
  final String roadmapId;
  final Map<String, dynamic> module;

  const ModuleDetailScreen({Key? key, required this.uid, required this.roadmapId, required this.module}) : super(key: key);

  @override
  State<ModuleDetailScreen> createState() => _ModuleDetailScreenState();
}

class _ModuleDetailScreenState extends State<ModuleDetailScreen> {
  late List<Map<String, dynamic>> topics;
  Map<String, bool> topicDone = {};
  String githubUrl = '';
  Map<String, dynamic>? submission;
  late TextEditingController _githubController;

  @override
  void initState() {
    super.initState();
    // Normalize topics: support both List and Map shapes coming from Realtime DB
    final rawTopics = widget.module['topics'];
    if (rawTopics == null) {
      topics = [];
    } else if (rawTopics is List) {
      topics = rawTopics.map((e) => e is Map ? Map<String, dynamic>.from(e as Map) : <String, dynamic>{}).toList();
    } else if (rawTopics is Map) {
      // Map may be LinkedHashMap<dynamic,dynamic> where values are topic maps
      topics = (rawTopics as Map).values.map((e) => e is Map ? Map<String, dynamic>.from(e as Map) : <String, dynamic>{}).toList();
    } else {
      topics = [];
    }
    for (var t in topics) {
      final id = (t['id'] ?? t['title'] ?? '').toString();
      topicDone[id] = false;
      // normalize id back into topic map if missing
      if (t['id'] == null) t['id'] = id;
    }
    _githubController = TextEditingController(text: githubUrl);
    _loadSubmission();
  }

  @override
  void dispose() {
    _githubController.dispose();
    super.dispose();
  }

  Future<void> _loadSubmission() async {
    final snap = await DatabaseService.instance.ref('user_roadmaps/${widget.uid}/${widget.roadmapId}/submissions/${widget.module['id']}').get();
    if (snap.exists && snap.value != null) {
      setState(() {
        submission = Map<String, dynamic>.from(snap.value as Map);
        githubUrl = submission?['githubUrl'] ?? '';
        _githubController.text = githubUrl;
      });
    }
  }

  Future<void> _submitProject() async {
    if (githubUrl.trim().isEmpty) return;
    await UserRoadmapService.submitProject(widget.uid, widget.roadmapId, widget.module['id'], githubUrl.trim());
    await _loadSubmission();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Project submitted (pending verification)')));
    _recomputeProgressIfNeeded();
  }

  Future<void> _verifySubmission() async {
    // For demo/testing: allow marking verified from UI (simulate instructor/auto verifier)
    await UserRoadmapService.verifySubmission(widget.uid, widget.roadmapId, widget.module['id']);
    await _loadSubmission();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Submission marked verified')));
    _recomputeProgressIfNeeded();
  }

  Future<void> _recomputeProgressIfNeeded() async {
    final allTopicsDone = topicDone.values.every((v) => v);
    final verified = submission?['verified'] == true;
    int progress = 0;
    if (allTopicsDone) progress = 50; // half progress for topics
    if (verified && allTopicsDone) progress = 100;

    final moduleState = {'progress': progress};
    await UserRoadmapService.updateModuleProgress(widget.uid, widget.roadmapId, widget.module['id'], moduleState);
    setState(() {});
  }

  Widget _resourceForTopic(String topic) {
    final ytQuery = Uri.encodeComponent(topic);
    final ytSearch = 'https://www.youtube.com/results?search_query=$ytQuery';
    final docs = 'https://developer.mozilla.org/search?q=${Uri.encodeComponent(topic)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: () => launchUrl(Uri.parse(ytSearch)),
          icon: Icon(Icons.play_circle_fill),
          label: Text('YouTube search'),
        ),
        TextButton.icon(
          onPressed: () => launchUrl(Uri.parse(docs)),
          icon: Icon(Icons.book),
          label: Text('Docs / Articles'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.module['title'] ?? 'Module')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.module['projectInstructions'] ?? '', style: TextStyle(fontSize: 14)),
          const SizedBox(height: 12),
          Text('Topics', style: Theme.of(context).textTheme.titleLarge),
          ...topics.map((t) {
            final tid = t['id'] as String;
            return CheckboxListTile(
              value: topicDone[tid] ?? false,
              title: Text(t['title'] ?? ''),
              onChanged: (v) async {
                setState(() => topicDone[tid] = v ?? false);
                await _recomputeProgressIfNeeded();
              },
              secondary: IconButton(
                icon: Icon(Icons.open_in_new),
                onPressed: () => launchUrl(Uri.parse('https://www.google.com/search?q=${Uri.encodeComponent(t['title'] ?? '')}')),
              ),
            );
          }).toList(),
          // Show resources for each topic if available
          ...topics.map((t) {
            final res = (t['resources'] as List?)?.cast<Map<String, dynamic>>() ?? [];
            if (res.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Resources for ${t['title']}', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                ...res.map((r) {
                  final url = r['url']?.toString() ?? '';
                  final title = r['title']?.toString() ?? (r['type']?.toString() ?? 'Resource');
                  return TextButton.icon(
                    onPressed: url.isNotEmpty ? () => launchUrl(Uri.parse(url)) : null,
                    icon: const Icon(Icons.link),
                    label: Text(title),
                  );
                }).toList(),
              ]),
            );
          }).toList(),
          const SizedBox(height: 12),
          Text('Project Submission', style: Theme.of(context).textTheme.titleLarge),
          TextField(
            decoration: InputDecoration(hintText: 'GitHub repo URL'),
            controller: _githubController,
            onChanged: (v) => githubUrl = v,
          ),
          const SizedBox(height: 8),
          Row(children: [
            ElevatedButton.icon(onPressed: _submitProject, icon: Icon(Icons.upload), label: Text('Submit')),
            const SizedBox(width: 8),
            ElevatedButton.icon(onPressed: _verifySubmission, icon: Icon(Icons.check), label: Text('Mark Verified')),
          ]),
          const SizedBox(height: 12),
          if (submission != null) ...[
            Text('Submission status: ${submission?['verified'] == true ? 'Verified' : 'Pending'}'),
            Text('URL: ${submission?['githubUrl'] ?? ''}'),
          ]
        ]),
      ),
    );
  }
}
