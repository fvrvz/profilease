export interface ProfessionMeta {
  value: string;
  label: string;
  sublabel: string;
  orgLabel: string;
  clientTerm: string;
  galleryDefaultCategory: string;
}

export const PROFESSION_CATALOG: readonly ProfessionMeta[] = [
  { value: 'barber', label: 'Barber & Grooming', sublabel: 'Barbershop, Hair Stylist, Beard Studio', orgLabel: 'Shop / Studio Name', clientTerm: 'Client', galleryDefaultCategory: 'Haircuts & Styling' },
  { value: 'salon', label: 'Salon & Beauty', sublabel: 'Hair Salon, Spa, Makeup Artist, Nails', orgLabel: 'Salon / Studio Name', clientTerm: 'Client', galleryDefaultCategory: 'Looks & Treatments' },
  { value: 'doctor', label: 'Doctor / Clinic', sublabel: 'MD, Dentist, Specialist, Medical Practice', orgLabel: 'Clinic / Hospital Name', clientTerm: 'Patient', galleryDefaultCategory: 'Clinic & Facilities' },
  { value: 'therapist', label: 'Therapist & Wellness', sublabel: 'Physio, Psychologist, Counselor', orgLabel: 'Practice / Center Name', clientTerm: 'Client', galleryDefaultCategory: 'Wellness Space' },
  { value: 'fitness', label: 'Fitness & Personal Trainer', sublabel: 'Gym Coach, Yoga, Pilates, Nutrition', orgLabel: 'Studio / Gym Name', clientTerm: 'Member', galleryDefaultCategory: 'Transformations & Training' },
  { value: 'teacher', label: 'Teacher / Tutor', sublabel: 'Educator, Coaching Class, Music, Languages', orgLabel: 'Academy / School Name', clientTerm: 'Student', galleryDefaultCategory: 'Classes & Workshops' },
  { value: 'photographer', label: 'Photographer & Videographer', sublabel: 'Weddings, Portraits, Commercial Shoots', orgLabel: 'Studio / Brand Name', clientTerm: 'Client', galleryDefaultCategory: 'Portfolio Shoots' },
  { value: 'consultant', label: 'Consultant / Coach', sublabel: 'Business, Career, Strategy, Finance', orgLabel: 'Firm / Practice Name', clientTerm: 'Client', galleryDefaultCategory: 'Case Studies & Events' },
  { value: 'lawyer', label: 'Lawyer / Legal', sublabel: 'Advocate, Legal Advisor, Notary', orgLabel: 'Law Firm / Chambers', clientTerm: 'Client', galleryDefaultCategory: 'Office & Credentials' },
  { value: 'home_services', label: 'Home & Local Services', sublabel: 'Interior, Repair, Electrician, Detailing', orgLabel: 'Business Name', clientTerm: 'Customer', galleryDefaultCategory: 'Completed Projects' },
  { value: 'freelancer', label: 'Designer / Developer', sublabel: 'Web, Product, Branding, Freelancer', orgLabel: 'Studio / Brand Name', clientTerm: 'Client', galleryDefaultCategory: 'Recent Work' },
  { value: 'business', label: 'Local Business / Other', sublabel: 'Any Service Business or Independent Pro', orgLabel: 'Business / Brand Name', clientTerm: 'Customer', galleryDefaultCategory: 'Showcase' },
];

export function getProfessionMeta(profession?: string | null): ProfessionMeta {
  return (
    PROFESSION_CATALOG.find((p) => p.value === profession) ||
    PROFESSION_CATALOG[PROFESSION_CATALOG.length - 1]
  );
}
