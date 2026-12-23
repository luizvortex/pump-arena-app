import 'package:flutter/material.dart';

class DungeonsPage extends StatelessWidget {
  const DungeonsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Masmorras'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildDungeonCard(
            context,
            title: 'Caverna dos Goblins',
            description: 'Masmorra iniciante. Perfeita para um aquecimento rápido.',
            level: 'Nv. 1',
            imagePath: 'assets/globlins/caverna-goblins.png',
            color: Colors.green,
          ),
          const SizedBox(height: 16),
          _buildDungeonCard(
            context,
            title: 'Caverna dos Esqueletos',
            description: 'Inimigos mortos-vivos aguardam. Requer resistência.',
            level: 'Nv. 5',
            imagePath: 'assets/skeletons/caverna-esqueleto.png',
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          _buildDungeonCard(
            context,
            title: 'Caverna dos Slimes',
            description: 'Um desafio gosmento para guerreiros avançados.',
            level: 'Nv. 10',
            imagePath: 'assets/slimes/caverna-slimes.png',
            color: Colors.teal,
          ),
        ],
      ),
      backgroundColor: const Color(0xFF121212),
    );
  }

  Widget _buildDungeonCard(BuildContext context, {
    required String title,
    required String description,
    required String level,
    required String imagePath,
    required Color color,
  }) {
    return Card(
      color: const Color(0xFF1E1E1E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () {
          // TODO: Navegar para detalhes da masmorra
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Entrando na $title...')),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color.withOpacity(0.5), width: 2),
                  image: DecorationImage(
                    image: AssetImage(imagePath),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            level,
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      description,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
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
}
