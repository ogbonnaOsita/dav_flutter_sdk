import 'package:dav_flutter_sdk/data/models/map_prediction_result.dart';
import 'package:flutter/material.dart';

class PredictionItem extends StatelessWidget {
  final MapPredictionResult prediction;
  final VoidCallback onTap;
  const PredictionItem(
      {super.key, required this.prediction, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Colors.grey.shade300),
          ),
        ),
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            const Opacity(
              opacity: 0.6,
              child: Icon(Icons.location_on),
            ),
            const SizedBox(width: 7),
            Expanded(child: Text(prediction.description)),
          ],
        ),
      ),
    );
  }
}
