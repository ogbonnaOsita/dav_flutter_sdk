// import 'package:flutter/material.dart';
// import 'package:dav_flutter_sdk/dav_core.dart';


// class DavApp extends StatelessWidget {
//   final String apiKey;
//   const DavApp({super.key, required this.apiKey});

//   @override
//   Widget build(BuildContext context) {
//     return FutureBuilder(
//         future: DAV.initialize(apiKey),
//         builder: (context, snapshot) {
//             if (snapshot.connectionState == ConnectionState.done){
//               return  MaterialApp(
//                   home: DAV.getVerificationWidget(),
//               );
//             } else if (snapshot.hasError){
//               return const Center(child: Text('Error initialing the SDK'));
//             } else {
//               return const Center(child: CircularProgressIndicator());
//             }
//         }
//     );

//   }
// }