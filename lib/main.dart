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
      title: 'Pokedex Pro',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.redAccent),
      ),
      home: const PokemonListScreen(),
    );
  }
}

// ฟังก์ชันช่วยเลือกสีตามประเภทโปเกมอน
Color getPokemonColor(String? type) {
  switch (type?.toLowerCase()) {
    case 'fire': return Colors.orangeAccent;
    case 'water': return Colors.blueAccent;
    case 'grass': return Colors.greenAccent.shade700;
    case 'electric': return Colors.amber;
    case 'poison': return Colors.purpleAccent;
    case 'psychic': return Colors.pinkAccent;
    case 'rock': return Colors.brown;
    case 'ground': return Colors.orange;
    case 'ice': return Colors.cyanAccent.shade400;
    case 'bug': return Colors.lightGreen;
    case 'ghost': return Colors.indigoAccent;
    case 'dragon': return Colors.deepPurpleAccent;
    default: return Colors.blueGrey;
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
  bool isGridView = true; 
  int offset = 0;

  @override
  void initState() {
    super.initState();
    fetchPokemonList();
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
    // แก้ไข: ลบ const ออกจาก Scaffold เพราะมีตัวแปร isGridView อยู่ภายใน
    return Scaffold(
      appBar: AppBar(
        // แก้ไข: เปลี่ยน FontWeight.black เป็น FontWeight.w900
        title: const Text('POKEDEX', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(isGridView ? Icons.view_list : Icons.grid_view),
            onPressed: () => setState(() => isGridView = !isGridView),
          )
        ],
      ),
      body: pokemonList.isEmpty && isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: isGridView ? _buildGrid() : _buildList(),
                ),
                // ส่วนของปุ่ม Load More
                if (pokemonList.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: isLoading ? null : fetchPokemonList,
                        icon: isLoading 
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.add),
                        label: Text(isLoading ? "LOADING..." : "LOAD MORE"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _buildList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      itemCount: pokemonList.length,
      itemBuilder: (context, index) => _buildPokemonCard(pokemonList[index]),
    );
  }

  Widget _buildGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(10),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, 
        childAspectRatio: 0.85,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: pokemonList.length,
      itemBuilder: (context, index) => _buildPokemonCard(pokemonList[index]),
    );
  }

  Widget _buildPokemonCard(dynamic pokemon) {
    final String id = getPokemonId(pokemon['url']);
    final String name = pokemon['name'].toString().toUpperCase();
    final String imageUrl = 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/$id.png';

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => PokemonDetailScreen(name: name, url: pokemon['url'], id: id)
        )),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Hero(
              tag: 'pokemon-$id',
              child: Image.network(imageUrl, height: 100, errorBuilder: (c, e, s) => const Icon(Icons.help_outline)),
            ),
            const SizedBox(height: 10),
            Text('#${id.padLeft(3, '0')}', style: TextStyle(color: Colors.grey.shade600, fontSize: 12, fontWeight: FontWeight.bold)),
            // แก้ไข: เปลี่ยน FontWeight.black เป็น FontWeight.w900
            Text(name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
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
    final Color typeColor = isLoading 
        ? Colors.redAccent 
        : getPokemonColor(detail!['types'][0]['type']['name']);

    return Scaffold(
      backgroundColor: typeColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      body: isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.white))
        : Stack(
            children: [
              Column(
                children: [
                  const SizedBox(height: 180),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(top: 70, left: 25, right: 25, bottom: 30),
                        child: Column(
                          children: [
                            // แก้ไข: เปลี่ยน FontWeight.black เป็น FontWeight.w900
                            Text(widget.name, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              children: (detail!['types'] as List).map((t) {
                                return Chip(
                                  label: Text(t['type']['name'].toString().toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  backgroundColor: getPokemonColor(t['type']['name']),
                                  side: BorderSide.none,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 30),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _infoColumn("HEIGHT", "${detail!['height'] / 10} m"),
                                _infoColumn("WEIGHT", "${detail!['weight'] / 10} kg"),
                              ],
                            ),
                            const SizedBox(height: 40),
                            const Align(alignment: Alignment.centerLeft, child: Text("BASE STATS", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                            const Divider(),
                            _buildStats(typeColor),
                            const SizedBox(height: 30),
                            const Align(alignment: Alignment.centerLeft, child: Text("ABILITIES", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                            const Divider(),
                            _buildAbilities(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Hero(
                  tag: 'pokemon-${widget.id}',
                  child: Image.network(imageUrl, height: 220),
                ),
              ),
            ],
          ),
    );
  }

  Widget _infoColumn(String label, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }

  Widget _buildAbilities() {
    return Wrap(
      spacing: 10,
      children: (detail!['abilities'] as List).map((a) => Chip(
        label: Text(a['ability']['name'].toString().toUpperCase()),
        backgroundColor: Colors.grey.shade100,
      )).toList(),
    );
  }

  Widget _buildStats(Color color) {
    return Column(
      children: (detail!['stats'] as List).map((s) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(width: 80, child: Text(s['stat']['name'].toString().toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: s['base_stat'] / 150,
                  color: color,
                  backgroundColor: Colors.grey.shade200,
                  minHeight: 10,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(s['base_stat'].toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      )).toList(),
    );
  }
}