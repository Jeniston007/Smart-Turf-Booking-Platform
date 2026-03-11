// import 'package:flutter/material.dart';
// import 'package:webview_flutter/webview_flutter.dart';
 

// class WebViewLauncher extends StatefulWidget {
//   final String url;

//   const WebViewLauncher({super.key, required this.url});

//   @override
//   State<WebViewLauncher> createState() => _WebViewLauncherState();
// }

// class _WebViewLauncherState extends State<WebViewLauncher> {
//   late final WebViewController _controller;
//   bool canGoBack = false;
//   bool canGoForward = false;

//   @override
//   void initState() {
//     super.initState();
//     _controller = WebViewController()
//       ..setJavaScriptMode(JavaScriptMode.unrestricted)
//       ..setNavigationDelegate(
//         NavigationDelegate(
//           onPageFinished: (url) async {
//             final back = await _controller.canGoBack();
//             final forward = await _controller.canGoForward();
//             setState(() {
//               canGoBack = back;
//               canGoForward = forward;
//             });
//           },
//         ),
//       )
//       ..loadRequest(Uri.parse(widget.url));
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Web View'),
//         actions: <Widget>[
//           IconButton(
//             icon: const Icon(Icons.refresh),
//             onPressed: () async {
//               await _controller.reload();
//             },
//           ),
//           IconButton(
//             icon: const Icon(Icons.arrow_back),
//             onPressed: canGoBack
//                 ? () async {
//                     if (await _controller.canGoBack()) {
//                       await _controller.goBack();
//                     }
//                   }
//                 : null,
//           ),
//           IconButton(
//             icon: const Icon(Icons.arrow_forward),
//             onPressed: canGoForward
//                 ? () async {
//                     if (await _controller.canGoForward()) {
//                       await _controller.goForward();
//                     }
//                   }
//                 : null, 
//           ),
//         ],
//       ),
//       body: WebViewWidget(controller: _controller),
//     );
//   }
// }
