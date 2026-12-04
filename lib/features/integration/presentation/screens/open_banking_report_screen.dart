import 'package:flutter/material.dart';

class OpenBankingReportScreen extends StatelessWidget {
  const OpenBankingReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Open Banking & Regulations Report'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildSectionCard(
            context,
            title: '1. Real Open-Banking APIs & OAuth 2.0 / FAPI',
            content: 'Modern open-banking ecosystems rely on Financial-grade API (FAPI) security profiles built on top of OAuth 2.0 and OpenID Connect. '
                'Third-party providers (TPPs) securely connect to Account Servicing Payment Service Providers (ASPSPs / Banks) using mutual TLS (mTLS), '
                'strong customer authentication (SCA), and tokenized consent frameworks without storing user banking passwords.',
          ),
          const SizedBox(height: 16),
          _buildSectionCard(
            context,
            title: '2. Vietnam Open-Banking Regulations (SBV)',
            content: 'The State Bank of Vietnam (SBV / Ngân hàng Nhà nước) is actively framing policies and secure sandbox environments '
                'for open Application Programming Interfaces (APIs) in banking. Key regulatory pillars include data privacy protection, '
                'explicit customer consent for data sharing under Decree 13/2023/ND-CP on Personal Data Protection, '
                'and standardized API protocols across commercial banks (e.g., Vietcombank, BIDV, Techcombank, VPBank).',
          ),
          const SizedBox(height: 16),
          _buildSectionCard(
            context,
            title: '3. Our Mock Implementation vs. Production Open Banking',
            content: '• Mock Implementation: Simulates API handshakes, CSV statement parsing, and notification text parsing locally on device '
                'to provide zero-friction testing and offline financial aggregation.\n\n'
                '• Production Open Banking: Requires certified TPP licensing, direct RESTful API integration with bank gateways, '
                'webhook event streams for real-time transaction updates, and hardware-backed cryptographic key storage.',
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(BuildContext context, {required String title, required String content}) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
            const SizedBox(height: 12),
            Text(content, style: const TextStyle(fontSize: 14, height: 1.5)),
          ],
        ),
      ),
    );
  }
}
