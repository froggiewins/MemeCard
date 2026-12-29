# Meme Card test shop

A preview page for Meme Card trading cards, to see whether people want them. Nothing is for sale and there is no checkout.

Visitors can browse the cards, open a free test pack, press "I'd buy this", join the launch count and vote in polls. Every visit and click is counted in Supabase under a random code kept in the visitor's browser, never a name or email.

## Set up

1. In Supabase, open **SQL Editor**, paste all of `supabase-setup.sql` and press **Run**.
2. In Supabase, open **Project Settings > API** and copy the **Project URL** and the public **anon** key.
3. Open `config.js` here on GitHub, press the pencil to edit, paste both between the quotes and commit. Never paste the service_role or secret key.
4. In this repo's **Settings > Pages**, set the source to **Deploy from a branch**, branch `main`, folder `/ (root)`.

## See the results

Open the page with `#results` at the end of its address. Totals are public (counts only), so anyone who adds `#results` can see them too.

Card pictures for Internal Screaming and So Close are public domain (Edvard Munch and Michelangelo). The other eight cards show placeholders until each meme's owner gives permission.
