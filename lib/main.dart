import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PokeAPI Demo',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.red),
      ),
      home: const PokemonListScreen(),
    );
  }
}

class PokemonListScreen extends StatefulWidget {
  const PokemonListScreen({super.key});

  @override
  State<PokemonListScreen> createState() => _PokemonListScreenState();
}

class _PokemonListScreenState extends State<PokemonListScreen> {
  List<dynamic> pokemonList = [];
  bool isLoading = false;
  bool isGridView = false; 
  int offset = 0; 
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    fetchPokemonList();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200 && !isLoading) {
        fetchPokemonList();
      }
    });
  }

  Future<void> fetchPokemonList() async {
    if (isLoading) return;
    setState(() => isLoading = true);

    try {
      final url = Uri.parse('https://pokeapi.co/api/v2/pokemon?limit=20&offset=$offset');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          pokemonList.addAll(data['results']);
          offset += 20;
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  String getPokemonId(String url) {
    return url.split('/').reversed.elementAt(1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pokedex'),
        backgroundColor: Colors.redAccent,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(isGridView ? Icons.list : Icons.grid_view),
            onPressed: () => setState(() => isGridView = !isGridView),
          )
        ],
      ),
      body: pokemonList.isEmpty && isLoading
          ? const Center(child: CircularProgressIndicator())
          : isGridView ? _buildGrid() : _buildList(),
    );
  }

  Widget _buildList() {
    return ListView.builder(
      controller: _scrollController,
      itemCount: pokemonList.length + (isLoading ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == pokemonList.length) return const Center(child: Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator()));
        return _buildPokemonCard(pokemonList[index]);
      },
    );
  }

  Widget _buildGrid() {
    return GridView.builder(
      controller: _scrollController,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.9),
      itemCount: pokemonList.length + (isLoading ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == pokemonList.length) return const Center(child: CircularProgressIndicator());
        return _buildPokemonCard(pokemonList[index]);
      },
    );
  }

  Widget _buildPokemonCard(dynamic pokemon) {
    final String id = getPokemonId(pokemon['url']);
    final String name = pokemon['name'].toString().toUpperCase();
    final String imageUrl = 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/$id.png';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => PokemonDetailScreen(name: name, url: pokemon['url'], id: id)
        )),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Hero(
              tag: 'pokemon-$id',
              child: Image.network(imageUrl, height: isGridView ? 100 : 80, errorBuilder: (c, e, s) => const Icon(Icons.help_outline)),
            ),
            Text('#$id', style: const TextStyle(color: Colors.grey, fontSize: 12)),
            Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class PokemonDetailScreen extends StatefulWidget {
  final String name;
  final String url;
  final String id;
  const PokemonDetailScreen({super.key, required this.name, required this.url, required this.id});

  @override
  State<PokemonDetailScreen> createState() => _PokemonDetailScreenState();
}

class _PokemonDetailScreenState extends State<PokemonDetailScreen> {
  Map<String, dynamic>? detail;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchDetail();
  }

  Future<void> fetchDetail() async {
    try {
      final response = await http.get(Uri.parse(widget.url));
      if (response.statusCode == 200) {
        setState(() {
          detail = jsonDecode(response.body);
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String imageUrl = 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/${widget.id}.png';

    return Scaffold(
      appBar: AppBar(title: Text(widget.name), backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
      body: isLoading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 30),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(50)),
                  ),
                  child: Hero(tag: 'pokemon-${widget.id}', child: Image.network(imageUrl, height: 250)),
                ),
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      Text(widget.name, style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        children: (detail!['types'] as List).map((t) => Chip(
                          label: Text(t['type']['name'].toString().toUpperCase(), style: const TextStyle(color: Colors.white)),
                          backgroundColor: Colors.orange,
                        )).toList(),
                      ),
                      const SizedBox(height: 30),
                      _buildStatsSection(),
                    ],
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildStatsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Base Stats", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const Divider(),
        ...(detail!['stats'] as List).map((s) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              SizedBox(width: 90, child: Text(s['stat']['name'].toString().toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
              Expanded(child: LinearProgressIndicator(
                value: s['base_stat'] / 200, 
                color: Colors.green,
                backgroundColor: Colors.grey.shade200,
                minHeight: 10,
              )),
              const SizedBox(width: 15),
              Text(s['base_stat'].toString()),
            ],
          ),
        )),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _infoItem("Height", "${detail!['height'] / 10} m"),
            _infoItem("Weight", "${detail!['weight'] / 10} kg"),
          ],
        )
      ],
    );
  }

  Widget _infoItem(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.grey)),
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ],
    );
  }
}