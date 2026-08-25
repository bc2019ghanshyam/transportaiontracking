// lib/screens/procurement/procurement_trips_page.dart
import 'package:flutter/material.dart';
import '../../services/procurement_service.dart';
import 'export_pdf_modal.dart';

class ProcurementTripsPage extends StatefulWidget {
  const ProcurementTripsPage({super.key});

  @override
  State<ProcurementTripsPage> createState() => _ProcurementTripsPageState();
}

class _ProcurementTripsPageState extends State<ProcurementTripsPage> {
  late Future<Map<String, dynamic>> _dataFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _dataFuture = ProcurementService.getProcurementData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text('Procurement Records'),
        backgroundColor: Colors.teal,
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Export PDF',
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => const ExportPdfModal(),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _dataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.teal),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error loading data: ${snapshot.error}',
                style: const TextStyle(color: Colors.redAccent),
              ),
            );
          }

          final summary = snapshot.data?['summary'] ?? {};
          final List trips = snapshot.data?['trips'] ?? [];

          final double today =
              double.tryParse(summary['today_spend']?.toString() ?? '0') ?? 0.0;
          final double week =
              double.tryParse(summary['week_spend']?.toString() ?? '0') ?? 0.0;
          final double month =
              double.tryParse(summary['month_spend']?.toString() ?? '0') ?? 0.0;
          final double total =
              double.tryParse(summary['total_spend']?.toString() ?? '0') ?? 0.0;

          return Column(
            children: [
              // 1. FINANCIAL SUMMARY HUD
              Container(
                padding: const EdgeInsets.all(16),
                color: const Color(0xFF1E293B),
                child: Column(
                  children: [
                    Row(
                      children: [
                        _StatCard(
                          title: 'Today',
                          amount: today,
                          color: Colors.blueAccent,
                        ),
                        const SizedBox(width: 8),
                        _StatCard(
                          title: 'This Week',
                          amount: week,
                          color: Colors.amberAccent,
                        ),
                        const SizedBox(width: 8),
                        _StatCard(
                          title: 'This Month',
                          amount: month,
                          color: Colors.greenAccent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.teal.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.tealAccent),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Logistics Expenditure:',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '\$${total.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: Colors.tealAccent,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // 2. TRIPS LIST
              Expanded(
                child: trips.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 64,
                              color: Colors.grey.shade600,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'No Approved Trip Records Found',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Trips approved by Admin/Approver will appear here.',
                              style: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: trips.length,
                        itemBuilder: (context, index) {
                          final trip = trips[index];
                          final int id = trip['id'] ?? (index + 1);
                          final String driver = (trip['user'] ?? 'Driver')
                              .toString();
                          final String start =
                              (trip['start_location'] ??
                                      trip['start location'] ??
                                      'Origin')
                                  .toString();
                          final String status = (trip['status'] ?? 'approved')
                              .toString()
                              .toUpperCase();
                          final double amt =
                              double.tryParse(
                                trip['trip_amount']?.toString() ?? '0',
                              ) ??
                              0.00;
                          final List stops = trip['stops'] is List
                              ? trip['stops']
                              : [];

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            color: const Color(0xFF1E293B),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(color: Colors.white10),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              'Trip #$id',
                                              style: const TextStyle(
                                                color: Colors.tealAccent,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.green.shade900
                                                    .withValues(alpha: 0.4),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                status,
                                                style: const TextStyle(
                                                  color: Colors.greenAccent,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Driver: $driver',
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          'Origin: $start',
                                          style: const TextStyle(
                                            color: Colors.blueAccent,
                                            fontSize: 13,
                                          ),
                                        ),
                                        if (stops.isNotEmpty)
                                          for (var s in stops)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                left: 6,
                                                top: 2,
                                              ),
                                              child: Text(
                                                '➔ ${s['destination_name'] ?? 'Stop'}',
                                                style: const TextStyle(
                                                  color: Colors.white60,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '\$${amt.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          color: Colors.greenAccent,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        trip['created_at']
                                                ?.toString()
                                                .split('T')
                                                .first ??
                                            '',
                                        style: TextStyle(
                                          color: Colors.grey.shade500,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final double amount;
  final Color color;
  const _StatCard({
    required this.title,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
            ),
            const SizedBox(height: 4),
            Text(
              '\$${amount.toStringAsFixed(0)}',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
