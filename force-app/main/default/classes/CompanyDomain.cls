/**
 * Turns an email or a website into a plain company domain, such as "acme.com".
 * Both sides go through this class, so a lead and an account are compared like for like.
 */
public class CompanyDomain {
    // Shared mail providers. Two people at gmail.com don't work for the same company.
    private static final Set<String> FREE_MAIL = new Set<String>{
        'gmail.com', 'googlemail.com', 'outlook.com', 'hotmail.com', 'hotmail.es', 'live.com',
        'yahoo.com', 'yahoo.es', 'icloud.com', 'proton.me', 'protonmail.com'
    };

    /** Returns null when the email is blank, has no domain, or belongs to a shared mail provider. */
    public static String fromEmail(String email) {
        if (String.isBlank(email)) {
            return null;
        }
        String domain = email.trim().toLowerCase().substringAfterLast('@');
        return String.isBlank(domain) || FREE_MAIL.contains(domain) ? null : domain;
    }

    /** Drops the protocol, "www." and everything after the domain. Returns null if nothing usable is left. */
    public static String fromWebsite(String website) {
        if (String.isBlank(website)) {
            return null;
        }
        String domain = website.trim()
            .toLowerCase()
            .replaceFirst('^https?://', '')
            .replaceFirst('^www\\.', '')
            .replaceFirst('[/?#:].*$', '');
        return domain.contains('.') ? domain : null;
    }
}
