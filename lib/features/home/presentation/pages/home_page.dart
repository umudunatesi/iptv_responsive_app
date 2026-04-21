import 'package:flutter/material.dart';
import '../widgets/iptv_landscape_home.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: IptvLandscapeHome(),
      ),
    );
  }
}