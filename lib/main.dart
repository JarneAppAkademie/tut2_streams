import 'dart:async';
import 'package:flutter/material.dart';

void main() => runApp(const SimplePipelineApp());

class SimplePipelineApp extends StatelessWidget {
  const SimplePipelineApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stream',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const PipelinePage(),
    );
  }
}

class Product {
  final String name;
  final double price;
  final int stock;
  const Product(this.name, this.price, this.stock);
}

class PipelinePage extends StatefulWidget {
  const PipelinePage({super.key});
  @override
  State<PipelinePage> createState() => _PipelinePageState();
}

class _PipelinePageState extends State<PipelinePage> {
  final _ctrl = StreamController<List<Product>>.broadcast();

  // Pipelines
  late final Stream<List<Product>> distinctPricesStream;
  late final Stream<List<Product>> inStockStream;
  late final Stream<List<Product>> skipFirstTwoStream;

  // Dummy Data
  final List<List<Product>> _updates = [
    [
      Product('Kopfhörer', 59.9, 5),
      Product('USB-C Hub', 29.9, 0),
      Product('Webcam', 49.0, 2),
    ],
    [
      Product('Kopfhörer', 59.9, 5),
      Product('USB-C Hub', 29.9, 0),
      Product('Webcam', 49.0, 0),
    ], // gleich wie vorher
    [
      Product('Kopfhörer', 69.9, 3),
      Product('USB-C Hub', 29.9, 1),
      Product('Webcam', 49.0, 0),
    ],
    [
      Product('Kopfhörer', 69.9, 3),
      Product('USB-C Hub', 29.9, 1),
      Product('Webcam', 49.0, 0),
    ], // wieder gleich
    [
      Product('Kopfhörer', 79.9, 0),
      Product('USB-C Hub', 29.9, 2),
      Product('Webcam', 59.0, 1),
    ],
  ];
  int _index = 0;

  @override
  void initState() {
    super.initState();

    final productsStream = _ctrl.stream;

    // where: Nur Produkte mit Lagerbestand

    inStockStream = productsStream.map(
      (products) => products.where((product) => product.stock > 0).toList(),
    );

    // skip: die ersten 2 Elemente überspringen (z. B. "alte Daten ignorieren",)

    skipFirstTwoStream = productsStream.skip(2);

    // distinct: Nur neue Preislisten durchlassen

    distinctPricesStream = productsStream.distinct((prev, next) {
      if (prev.length != next.length) return false;
      for (int i = 0; i < prev.length; i++) {
        if (prev[i].name != next[i].name ||
            prev[i].price != next[i].price ||
            prev[i].stock != next[i].stock) {
          return false;
        }
      }
      return true;
    });

    // Erste Daten sofort reinschieben
    _ctrl.add(_updates.first);
  }

  void _nextUpdate() {
    _index = (_index + 1) % _updates.length;
    _ctrl.add(_updates[_index]);
  }

  @override
  void dispose() {
    _ctrl.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Streams')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nextUpdate,
        icon: const Icon(Icons.skip_next),
        label: const Text('Nächste Aktualisierung'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Section(
            title: 'Quelle: alle Produkte',
            child: StreamBuilder<List<Product>>(
              stream: _ctrl.stream,
              builder: (_, snapshot) {
                if (snapshot.hasData) {
                  final list = snapshot.data ?? [];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: list
                        .map(
                          (product) => Text(
                            '${product.name}: €${product.price} (Stock: ${product.stock})',
                          ),
                        )
                        .toList(),
                  );
                } else {
                  return CircularProgressIndicator();
                }
              },
            ),
          ),

          Section(
            title: 'Pipeline 1: distinct',
            child: StreamBuilder<List<Product>>(
              stream: distinctPricesStream,
              builder: (_, snapshot) {
                if (snapshot.hasData) {
                  final list = snapshot.data ?? [];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: list
                        .map(
                          (product) => Text(
                            '${product.name}: €${product.price} (Stock: ${product.stock})',
                          ),
                        )
                        .toList(),
                  );
                } else {
                  return CircularProgressIndicator();
                }
              },
            ),
          ),

          Section(
            title: 'Pipeline 2: where',
            child: StreamBuilder<List<Product>>(
              stream: inStockStream,
              builder: (_, snapshot) {
                if (snapshot.hasData) {
                  final list = snapshot.data ?? [];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: list
                        .map(
                          (product) => Text(
                            '${product.name}: €${product.price} (Stock: ${product.stock})',
                          ),
                        )
                        .toList(),
                  );
                } else {
                  return CircularProgressIndicator();
                }
              },
            ),
          ),

          Section(
            title: 'Pipeline 3: skip',
            child: StreamBuilder<List<Product>>(
              stream: skipFirstTwoStream,
              builder: (_, s) {
                final list = s.data ?? [];
                return list.isEmpty
                    ? const Text('Noch nichts (warte auf spätere Updates)')
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: list
                            .map(
                              (product) => Text(
                                '${product.name}: €${product.price} (Stock: ${product.stock})',
                              ),
                            )
                            .toList(),
                      );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class Section extends StatelessWidget {
  const Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}
