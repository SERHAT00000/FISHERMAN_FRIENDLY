import 'package:flutter/material.dart';
import 'database_helper.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FishListPage extends StatefulWidget {
  final String title;
  final int filter;
  const FishListPage({super.key, required this.title, required this.filter});

  @override
  State<FishListPage> createState() => _FishListPageState();
}

class _FishListPageState extends State<FishListPage> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    _future = DatabaseHelper().getFishes(caughtStatus: widget.filter);
  }

  Future<void> _deleteItem(String docId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text('Kaydı Sil'),
        content: const Text('Bu kaydı silmek istediğinizden emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DatabaseHelper().deleteFishFromHistory(docId);
      if (mounted) setState(() => _loadData());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: const Color(0xFF1A3C5A),
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("Kayıt bulunamadı."));
          }

          final list = snapshot.data!;
          return ListView.builder(
            itemCount: list.length,
            itemBuilder: (context, index) {
              final item = list[index];

              String dateStr = "";
              if (item['timestamp'] is Timestamp) {
                dateStr = DateFormat(
                  'dd.MM.yyyy HH:mm',
                ).format((item['timestamp'] as Timestamp).toDate());
              }

              final fishName = item['name']?.toString() ?? "BELİRSİZ";
              final details = DatabaseHelper().getFishDetails(fishName);
              final imageAsset = details?['imageAsset'];
              final imageUrl = item['imageUrl'] ?? details?['imageUrl'];
              final howToCatch =
                  item['howToCatch'] ??
                  details?['howToCatch'] ??
                  "Bu balık için avlanma bilgisi henüz eklenmedi.";
              final info =
                  item['info'] ?? details?['info'] ?? "Bilgi bulunmuyor.";
              final docId = item['docId'] as String?;

              // Ansiklopedik veriler
              final encyclopediaDetails =
                  details?['details'] as Map<String, dynamic>?;
              final banSeasonText =
                  details?['banSeasonText'] as String? ?? "Bilgi yok";
              final legalMinLength = details?['legalMinLength'];
              final fullyProtected = details?['fullyProtected'] == true;
              final isBanned = DatabaseHelper().isFishInBanSeason(fishName);

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                clipBehavior: Clip.antiAlias,
                elevation: 3,
                child: ExpansionTile(
                  leading: const Icon(
                    Icons.set_meal,
                    color: Color(0xFF1A6B6B),
                    size: 30,
                  ),
                  title: Text(
                    fishName.toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  subtitle: widget.filter == 1
                      ? Text(
                          "Tarih: $dateStr\nGüven: %${((item['confidence'] ?? 0) * 100).toStringAsFixed(1)}",
                          style: TextStyle(
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        )
                      : Text(
                          info,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                  trailing: widget.filter == 1 && docId != null
                      ? IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                          onPressed: () => _deleteItem(docId),
                        )
                      : null,
                  children: [
                    // Görsel
                    if (imageAsset != null)
                      Image.asset(
                        imageAsset,
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _brokenImagePlaceholder(),
                      )
                    else if (imageUrl != null)
                      Image.network(
                        imageUrl,
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _brokenImagePlaceholder(),
                      ),

                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Hakkında ─────────────────────────────────────
                          _SectionHeader(
                            icon: Icons.info_outline,
                            label: "Hakkında",
                            color: const Color(0xFF1A6B6B),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            info,
                            style: const TextStyle(fontSize: 15, height: 1.5),
                          ),

                          // ── Nasıl Tutulur ─────────────────────────────────
                          const SizedBox(height: 20),
                          _SectionHeader(
                            icon: Icons.phishing,
                            label: "Nasıl Tutulur?",
                            color: Colors.deepOrange,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            howToCatch,
                            style: const TextStyle(fontSize: 15, height: 1.5),
                          ),

                          // ── Ansiklopedi & Av Yasağı (sadece ansiklopedi listesinde) ──
                          if (widget.filter != 1) ...[
                            const SizedBox(height: 16),
                            _BanSeasonBanner(
                              isBanned: isBanned,
                              fullyProtected: fullyProtected,
                              banSeasonText: banSeasonText,
                              legalMinLength: legalMinLength,
                            ),
                            if (encyclopediaDetails != null) ...[
                              const SizedBox(height: 20),
                              _SectionHeader(
                                icon: Icons.menu_book_outlined,
                                label: "Ansiklopedik Bilgi",
                                color: const Color(0xFF1A3C5A),
                              ),
                              const SizedBox(height: 10),
                              _EncyclopediaGrid(data: encyclopediaDetails),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _brokenImagePlaceholder() => Container(
    height: 100,
    color: Colors.grey.shade200,
    child: const Center(
      child: Icon(Icons.broken_image, size: 40, color: Colors.grey),
    ),
  );
}

// ── Av Yasağı Banner ─────────────────────────────────────────────────────────
class _BanSeasonBanner extends StatelessWidget {
  final bool isBanned;
  final bool fullyProtected;
  final String banSeasonText;
  final dynamic legalMinLength;

  const _BanSeasonBanner({
    required this.isBanned,
    required this.fullyProtected,
    required this.banSeasonText,
    required this.legalMinLength,
  });

  @override
  Widget build(BuildContext context) {
    final Color bgColor = fullyProtected
        ? Colors.purple.shade50
        : isBanned
        ? Colors.red.shade50
        : Colors.green.shade50;

    final Color borderColor = fullyProtected
        ? Colors.purple.shade300
        : isBanned
        ? Colors.red.shade300
        : Colors.green.shade300;

    final Color iconColor = fullyProtected
        ? Colors.purple.shade700
        : isBanned
        ? Colors.red.shade700
        : Colors.green.shade700;

    final IconData icon = fullyProtected
        ? Icons.shield_outlined
        : isBanned
        ? Icons.do_not_disturb_on_outlined
        : Icons.check_circle_outline;

    final String statusText = fullyProtected
        ? "Koruma Altında"
        : isBanned
        ? "Av Yasağı Aktif"
        : "Avlanabilir";

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 20),
              const SizedBox(width: 8),
              Text(
                statusText,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: iconColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _InfoRow(
            icon: Icons.calendar_month_outlined,
            label: "Yasak Dönemi",
            value: banSeasonText,
            iconColor: iconColor,
          ),
          if (legalMinLength != null) ...[
            const SizedBox(height: 4),
            _InfoRow(
              icon: Icons.straighten,
              label: "Yasal Min. Boy",
              value: "$legalMinLength cm",
              iconColor: iconColor,
            ),
          ],
        ],
      ),
    );
  }
}

// ── Ansiklopedik Veri Grid ────────────────────────────────────────────────────
class _EncyclopediaGrid extends StatelessWidget {
  final Map<String, dynamic> data;

  const _EncyclopediaGrid({required this.data});

  static const _labels = {
    'family': 'Familya',
    'scientificName': 'Bilimsel Ad',
    'habitat': 'Habitat',
    'avgLength': 'Ortalama Boy',
    'avgWeight': 'Ortalama Ağırlık',
    'lifespan': 'Yaşam Süresi',
    'diet': 'Beslenme',
    'behavior': 'Davranış',
    'distribution': 'Dağılım',
    'reproduction': 'Üreme',
    'conservationStatus': 'Koruma Durumu',
    'flavor': 'Lezzet Profili',
    'funFact': 'İlginç Bilgi',
    'sizeNames': 'Boy İsimleri',
  };

  static const _icons = {
    'family': Icons.account_tree_outlined,
    'scientificName': Icons.science_outlined,
    'habitat': Icons.water_outlined,
    'avgLength': Icons.straighten,
    'avgWeight': Icons.monitor_weight_outlined,
    'lifespan': Icons.hourglass_bottom_outlined,
    'diet': Icons.restaurant_outlined,
    'behavior': Icons.psychology_outlined,
    'distribution': Icons.map_outlined,
    'reproduction': Icons.child_friendly_outlined,
    'conservationStatus': Icons.eco_outlined,
    'flavor': Icons.restaurant_menu_outlined,
    'funFact': Icons.lightbulb_outline,
    'sizeNames': Icons.format_list_bulleted,
  };

  @override
  Widget build(BuildContext context) {
    final entries = _labels.entries
        .where((e) => data.containsKey(e.key) && data[e.key] != null)
        .toList();

    return Column(
      children: entries.map((e) {
        final icon = _icons[e.key] ?? Icons.info_outline;
        final isFunFact = e.key == 'funFact';
        final isConservation = e.key == 'conservationStatus';

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isFunFact
                ? Colors.amber.shade50
                : isConservation
                ? Colors.teal.shade50
                : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isFunFact
                  ? Colors.amber.shade200
                  : isConservation
                  ? Colors.teal.shade200
                  : Colors.grey.shade200,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                size: 18,
                color: isFunFact
                    ? Colors.amber.shade700
                    : isConservation
                    ? Colors.teal.shade700
                    : const Color(0xFF1A3C5A),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.value,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      data[e.key].toString(),
                      style: const TextStyle(fontSize: 14, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

// ── Yardımcı Widget'lar ───────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _SectionHeader({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: iconColor),
        const SizedBox(width: 6),
        Text(
          "$label: ",
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
      ],
    );
  }
}
