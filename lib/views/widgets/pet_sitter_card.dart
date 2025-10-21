import 'package:flutter/material.dart';
import '../pages/pet_sitter_models.dart';

class PetSitterCard extends StatelessWidget {
  final PetSitter sitter;
  final VoidCallback onTap;
  final VoidCallback? onChatTap;

  const PetSitterCard({
    Key? key,
    required this.sitter,
    required this.onTap,
    this.onChatTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Debug: Print the sitter ID to console
    print('PetSitter ID: ${sitter.id}');

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        elevation: 3,
        shadowColor: const Color(0xFF429FF2).withOpacity(0.15),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Profile Image with circular gradient border
                Container(
                  width: 84,
                  height: 84,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF64ADEF),
                        Color(0xFFC2EBFF),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.grey[200],
                      image: sitter.imageUrl.isNotEmpty
                          ? DecorationImage(
                        image: NetworkImage(sitter.imageUrl),
                        fit: BoxFit.cover,
                      )
                          : null,
                    ),
                    child: sitter.imageUrl.isEmpty
                        ? const Icon(
                      Icons.person,
                      size: 40,
                      color: Color(0xFF429FF2),
                    )
                        : null,
                  ),
                ),
                const SizedBox(width: 16),

                // Information
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name with overflow handling
                      Text(
                        sitter.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0C1B4D),
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      const SizedBox(height: 4),

                      // Username with overflow handling
                      Text(
                        '@${sitter.name}',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w400,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      const SizedBox(height: 8),

                      // Rating Stars - only show if has ratings
                      if (sitter.totalRatings > 0) ...[
                        Row(
                          children: [
                            ...List.generate(5, (index) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 2),
                                child: Icon(
                                  index < sitter.averageRating.round()
                                      ? Icons.star
                                      : Icons.star_border,
                                  size: 16,
                                  color: Colors.amber,
                                ),
                              );
                            }),
                            const SizedBox(width: 6),
                            Text(
                              sitter.averageRating.toStringAsFixed(1),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],

                      // Location
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            size: 16,
                            color: Color(0xFF429FF2),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              sitter.location,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.black54,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Availability Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: sitter.isAvailable
                              ? const Color(0xFF429FF2).withOpacity(0.15)
                              : Colors.red[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: sitter.isAvailable
                                ? const Color(0xFF429FF2).withOpacity(0.3)
                                : Colors.red[200]!,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          sitter.isAvailable ? 'Available' : 'Unavailable',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: sitter.isAvailable
                                ? const Color(0xFF429FF2)
                                : Colors.red[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Chat Icon and Arrow Icon
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Chat Icon Button
                    if (onChatTap != null)
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF429FF2).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: const Icon(
                            Icons.chat_bubble_outline,
                            color: Color(0xFF429FF2),
                            size: 22,
                          ),
                          onPressed: onChatTap,
                          tooltip: 'Chat with sitter',
                        ),
                      ),
                    const SizedBox(height: 8),
                    // Arrow Icon
                    Icon(
                      Icons.chevron_right,
                      color: const Color(0xFF429FF2).withOpacity(0.5),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}