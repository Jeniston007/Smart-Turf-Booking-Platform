import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class HealthPlusScreen extends StatefulWidget {
  const HealthPlusScreen({super.key});

  @override
  State<HealthPlusScreen> createState() => _HealthPlusScreenState();
}

class _HealthPlusScreenState extends State<HealthPlusScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _positionAnimation;
  bool _isAnimating = false;

  @override
  void initState() {
    super.initState();

    // Animation controller
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );

    // Animation for vertical position (from bottom to top)
    _positionAnimation = Tween<double>(begin: 1.0, end: 0.1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    )..addListener(() {
        setState(() {});
      });
  }

  void _startAnimation() {
    setState(() {
      _isAnimating = true;
    });
    _controller.forward().then((_) {
      setState(() {
        _isAnimating = false;
      });
      _controller.reset();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F5FA),
      body: Stack(
        children: [
          Positioned(
            bottom: 0,
            child: Container(
              width: 165,
              height: 350,
              decoration: BoxDecoration(
                color: Colors.white, // Set the background color to white
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(100000),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(
                        0.5), // Shadow color with some transparency
                    spreadRadius: 5, // How far the shadow spreads
                    blurRadius: 7, // How blurry the shadow appears
                    offset:
                        const Offset(0, 3), // Offset in the x and y directions
                  ),
                ],
              ),
            ),
          ),
          Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 165,
                height: 350,
                decoration: BoxDecoration(
                  color: Colors.white, // Set the background color to white
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(100000),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(
                          0.5), // Shadow color with some transparency
                      spreadRadius: 5, // How far the shadow spreads
                      blurRadius: 7, // How blurry the shadow appears
                      offset: const Offset(
                          0, 3), // Offset in the x and y directions
                    ),
                  ],
                ),
              )),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 40),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Health Plus",
                      style: GoogleFonts.orbitron(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.black),
                    ),
                    const Icon(
                      Icons.add_circle,
                      color: Colors.redAccent,
                      size: 36,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    const Icon(
                      Icons.circle,
                      size: 10,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      "Neo band connected",
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
                const Spacer(),
                // Circular Reading Meter
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 250,
                      height: 250,
                      child: CircularProgressIndicator(
                        value: 0.3,
                        strokeWidth: 15,
                        color: Colors.green,
                        backgroundColor: Colors.grey.withOpacity(0.3),
                      ),
                    ),
                    SizedBox(
                      width: 200,
                      height: 200,
                      child: CircularProgressIndicator(
                        value: 0.6,
                        strokeWidth: 15,
                        color: Colors.green,
                        backgroundColor: Colors.green.withOpacity(0.2),
                      ),
                    ),
                    Column(
                      children: [
                        Text(
                          "120",
                          style: GoogleFonts.orbitron(
                            fontSize: 40,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        const Text(
                          "SYS mm/hg",
                          style: TextStyle(color: Colors.black),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          "5 sec left",
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
                const Spacer(),
                // Heart Rate and DIA Info
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        Text(
                          "72",
                          style: GoogleFonts.orbitron(
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                              color: Colors.black),
                        ),
                        Text(
                          "HEART RATE",
                          style: GoogleFonts.orbitron(
                              fontWeight: FontWeight.bold, color: Colors.black),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        Text(
                          "80",
                          style: GoogleFonts.orbitron(
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                              color: Colors.black),
                        ),
                        Text(
                          "DIA mm/hg",
                          style: GoogleFonts.orbitron(
                              fontWeight: FontWeight.bold, color: Colors.black),
                        ),
                      ],
                    ),
                  ],
                ),
                const Spacer(),
                // Bottom buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _bottomIconButton(Icons.bluetooth, ""),
                    GestureDetector(
                      onTap: _startAnimation,
                      child: _bottomIconButton(Icons.play_arrow, ""),
                    ),
                    _bottomIconButton(Icons.bar_chart, ""),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
          // Animated Wave
          if (_isAnimating)
            Positioned(
              left: size.width / 2 - 25, // Center horizontally
              top: size.height *
                  _positionAnimation.value *
                  0.65, // Move vertically
              child: const WaveWidget(),
            ),
        ],
      ),
    );
  }

  Widget _bottomIconButton(IconData icon, String label) {
    return Column(
      children: [
        Icon(
          icon,
          size: 36,
          color: Colors.blueAccent,
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: TextStyle(color: Colors.grey.shade700),
        ),
      ],
    );
  }
}

// Simple wave widget
class WaveWidget extends StatelessWidget {
  const WaveWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.blueAccent.withOpacity(0.6),
      ),
    );
  }
}
