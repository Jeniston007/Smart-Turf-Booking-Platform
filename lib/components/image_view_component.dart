import 'package:flutter/material.dart';

class ImageListingComponent extends StatefulWidget {
  final List<String> imageList; // List of image URLs or asset paths
  final bool isSelected;

  const ImageListingComponent(
      {Key? key,
      required this.imageList,
      required BoxFit fit,
      required this.isSelected})
      : super(key: key);

  @override
  _ImageListingComponentState createState() => _ImageListingComponentState();
}

class _ImageListingComponentState extends State<ImageListingComponent> {
  late String backgroundImage;

  @override
  void initState() {
    super.initState();
    backgroundImage =
        widget.imageList.isNotEmpty ? widget.imageList[0] : ''; // Default image
  }

  @override
  Widget build(BuildContext context) {
    return widget.imageList.isNotEmpty
        ? Column(
            children: [
              // Big Box with Background Image
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    image: backgroundImage.isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(backgroundImage),
                            fit: BoxFit.cover,
                          )
                        : null,
                    color: Colors.grey[100], // Light grey background
                  ),
                  child: Center(
                    child: backgroundImage.isEmpty
                        ? const Text(
                            'No Image Available',
                            style: TextStyle(
                              color: Colors.black45,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
              // Image Thumbnails Below
              Container(
                height: 100,
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.imageList.length,
                  itemBuilder: (context, index) {
                    final isSelected =
                        widget.imageList[index] == backgroundImage;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          backgroundImage = widget.imageList[index];
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4.0),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: isSelected ? 100 : 80,
                          height: isSelected ? 100 : 80,
                          margin: isSelected
                              ? const EdgeInsets.only(bottom: 20)
                              : null,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: isSelected ? Colors.blue : Colors.grey,
                              width: isSelected ? 2.0 : 1.0,
                            ),
                            borderRadius: BorderRadius.circular(4.0),
                            image: DecorationImage(
                              image: NetworkImage(widget.imageList[index]),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          )
        : SizedBox(
            height: 300, // Fixed height for the background image container
            width: double.infinity,
            child: Container(
              decoration: BoxDecoration(
                image: backgroundImage.isNotEmpty
                    ? DecorationImage(
                        image: NetworkImage(backgroundImage),
                        fit: BoxFit.cover,
                      )
                    : null,
                color: Colors.grey[200], // Placeholder background color
              ),
              child: const Center(
                child: Text(
                  'No Image Available',
                  style: TextStyle(
                    color: Colors.black45,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ));
  }
}
