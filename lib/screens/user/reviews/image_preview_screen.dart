import 'package:flutter/material.dart';

class ImagePreviewScreen extends StatelessWidget {
  final List<String> images;
  final int initialIndex;

  const ImagePreviewScreen(
      {super.key, required this.images, required this.initialIndex});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      backgroundColor: const Color.fromARGB(255, 39, 38, 38),
      body: Center(
        child: PageView.builder(
          controller: PageController(initialPage: initialIndex),
          itemCount: images.length,
          itemBuilder: (context, index) {
            return Hero(
              tag: images[index],
              child: Transform.scale(
                //   scale: 0.8, // Reduce image to half the size
                scaleX: 0.9,
                scaleY: 0.7,
                child: Image.network(images[index], fit: BoxFit.contain),
              ),
            );
          },
        ),
      ),
    );
  }
}
