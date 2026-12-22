import 'dart:io';

class TransactionModel {
  String type;
  String amount;
  String category;
  String date;
  String note;
  File? image;

  TransactionModel({
    required this.type,
    required this.amount,
    required this.category,
    required this.date,
    required this.note,
    this.image,
  });
}