import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/lead.dart';

class SearchableSelectionDialog extends StatefulWidget {
  final List<Employee> items;
  final String? initialValue;
  final String title;

  const SearchableSelectionDialog({
    super.key,
    required this.items,
    this.initialValue,
    this.title = 'Select Employee',
  });

  @override
  State<SearchableSelectionDialog> createState() =>
      _SearchableSelectionDialogState();
}

class _SearchableSelectionDialogState extends State<SearchableSelectionDialog> {
  final TextEditingController _searchController = TextEditingController();
  late List<Employee> _filteredItems;

  @override
  void initState() {
    super.initState();
    _filteredItems = widget.items;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterItems(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredItems = widget.items;
      } else {
        _filteredItems = widget.items
            .where(
              (item) =>
                  item.fullName.toLowerCase().contains(query.toLowerCase()) ||
                  (item.email?.toLowerCase().contains(query.toLowerCase()) ??
                      false),
            )
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 400,
        height: 500,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Text(
                  widget.title,
                  style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF111827),
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Color(0xFF9CA3AF)),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Search Bar
            TextField(
              controller: _searchController,
              onChanged: _filterItems,
              decoration: InputDecoration(
                hintText: 'Search...',
                hintStyle: GoogleFonts.inter(
                  color: const Color(0xFF9CA3AF),
                  fontSize: 14,
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  color: Color(0xFF6B7280),
                  size: 20,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // List
            Expanded(
              child: _filteredItems.isEmpty
                  ? Center(
                      child: Text(
                        'No items found',
                        style: GoogleFonts.inter(
                          color: const Color(0xFF9CA3AF),
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount:
                          _filteredItems.length + 1, // +1 for "Unassigned"
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          // Option for Unassigned
                          return ListTile(
                            title: Text(
                              'Unassigned',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF6B7280),
                              ),
                            ),
                            onTap: () {
                              Navigator.pop(context, 'Unassigned');
                            },
                            trailing:
                                widget.initialValue == null ||
                                    widget.initialValue == 'Unassigned'
                                ? const Icon(
                                    Icons.check,
                                    color: Color(0xFF6366F1),
                                    size: 20,
                                  )
                                : null,
                          );
                        }

                        final item = _filteredItems[index - 1];
                        final isSelected =
                            widget.initialValue == item.staffid.toString();

                        return ListTile(
                          title: Text(
                            item.fullName,
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w500,
                              color: isSelected
                                  ? const Color(0xFF6366F1)
                                  : const Color(0xFF111827),
                            ),
                          ),
                          subtitle: Text(
                            item.email ?? '',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: const Color(0xFF6B7280),
                            ),
                          ),
                          trailing: isSelected
                              ? const Icon(
                                  Icons.check,
                                  color: Color(0xFF6366F1),
                                  size: 20,
                                )
                              : null,
                          onTap: () {
                            Navigator.pop(context, item.staffid.toString());
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
