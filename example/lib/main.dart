import 'package:flutter/material.dart';

import 'demos/demo_registry.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Graphics Kit Example',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      debugShowCheckedModeBanner: false,
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Graphics Kit Example'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: ListView.builder(
        itemCount: chapters.length,
        itemBuilder: (context, index) {
          final chapter = chapters[index];
          final isEmpty = chapter.demos.isEmpty;

          if (isEmpty) {
            return ListTile(
              dense: true,
              visualDensity: VisualDensity.compact,
              title: Text(
                chapter.title,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade400,
                  fontStyle: FontStyle.italic,
                ),
              ),
              enabled: false,
            );
          }

          return ExpansionTile(
            dense: true,
            visualDensity: VisualDensity.compact,
            title: Text(chapter.title, style: const TextStyle(fontSize: 14)),
            children: chapter.demos.map((demo) {
              return ListTile(
                dense: true,
                visualDensity: VisualDensity.compact,
                title: Text(demo.title, style: const TextStyle(fontSize: 13)),
                subtitle: Text(
                  demo.subtitle,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
                contentPadding: const EdgeInsets.only(left: 32.0),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: demo.builder),
                  );
                },
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
