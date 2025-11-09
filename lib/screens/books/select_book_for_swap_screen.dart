import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/book_model.dart';
import '../../providers/book_provider.dart';
import '../../providers/swap_provider.dart';
import '../../providers/chat_provider.dart';

class SelectBookForSwapScreen extends StatefulWidget {
  final BookModel requestedBook;

  const SelectBookForSwapScreen({super.key, required this.requestedBook});

  @override
  State<SelectBookForSwapScreen> createState() =>
      _SelectBookForSwapScreenState();
}

class _SelectBookForSwapScreenState extends State<SelectBookForSwapScreen> {
  BookModel? _selectedBook;
  bool _isLoading = false;

  // Helper method to build book image from base64
  Widget _buildBookImage(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) {
      return Container(
        width: 50,
        height: 70,
        color: const Color(0xFF8B4513),
        child: const Icon(Icons.book, color: Colors.white, size: 30),
      );
    }

    try {
      final Uint8List imageBytes = base64Decode(imageUrl);
      return Image.memory(
        imageBytes,
        width: 50,
        height: 70,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: 50,
            height: 70,
            color: Colors.grey[300],
            child: const Icon(Icons.book, size: 30),
          );
        },
      );
    } catch (e) {
      return Container(
        width: 50,
        height: 70,
        color: Colors.grey[300],
        child: const Icon(Icons.book, size: 30),
      );
    }
  }

  Future<void> _submitSwapOffer() async {
    if (_selectedBook == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select a book to offer for the swap.'),
            backgroundColor: Colors.red),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final swapProvider = Provider.of<SwapProvider>(context, listen: false);
    final bookProvider = Provider.of<BookProvider>(context, listen: false);
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    final error = await swapProvider.createSwapOffer(
      requestedBookId: widget.requestedBook.id,
      offeredBookId: _selectedBook!.id,
      bookProvider: bookProvider,
      chatProvider: chatProvider,
    );

    if (mounted) {
      setState(() {
        _isLoading = false;
      });

      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.red),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Swap offer sent successfully!'),
              backgroundColor: Colors.green),
        );
        // Navigate back to the main screen or a confirmation screen
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookProvider = Provider.of<BookProvider>(context);
    final myAvailableBooks =
    bookProvider.myBooks.where((book) => book.isAvailable).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Your Book'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'You are requesting: ${widget.requestedBook.title} by ${widget.requestedBook.author}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E1E3F),
              ),
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              'Select one of your available books to offer:',
              style: TextStyle(fontSize: 16, color: Colors.grey[700]),
            ),
          ),
          Expanded(
            child: myAvailableBooks.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.library_books, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'You have no available books to offer.',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Go to My Listings to add books or\nmake your books available.',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: myAvailableBooks.length,
              itemBuilder: (context, index) {
                final book = myAvailableBooks[index];
                final isSelected = _selectedBook?.id == book.id;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: isSelected ? 4 : 2,
                  color: isSelected
                      ? const Color(0xFFE8B44D).withOpacity(0.3)
                      : Colors.white,
                  child: ListTile(
                    onTap: () {
                      setState(() {
                        _selectedBook = book;
                      });
                    },
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: _buildBookImage(book.imageUrl),
                    ),
                    title: Text(
                      book.title,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(book.author),
                        const SizedBox(height: 4),
                        Text(
                          'Condition: ${book.conditionString}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF1E1E3F),
                          ),
                        ),
                      ],
                    ),
                    trailing: isSelected
                        ? const Icon(Icons.check_circle,
                        color: Colors.green, size: 32)
                        : const Icon(Icons.circle_outlined,
                        color: Colors.grey, size: 32),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
              onPressed: _submitSwapOffer,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                backgroundColor: const Color(0xFFE8B44D),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.swap_horiz, color: Color(0xFF1E1E3F)),
                  SizedBox(width: 8),
                  Text(
                    'Confirm Swap Offer',
                    style: TextStyle(
                      color: Color(0xFF1E1E3F),
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}